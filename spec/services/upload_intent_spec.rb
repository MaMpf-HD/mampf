require "rails_helper"

RSpec.describe(UploadIntent) do
  include ActiveSupport::Testing::TimeHelpers

  let(:user) { create(:confirmed_user) }

  describe ".parse" do
    it "reads back what was minted" do
      medium = create(:valid_medium)
      token = described_class.mint(user: user, uploader_class: VideoUploader,
                                   target: medium, action: :update)

      intent = described_class.parse(token)

      expect(intent).to have_attributes(user_id: user.id, uploader: "VideoUploader",
                                        target_type: "Medium", target_id: medium.id,
                                        action: :update)
      expect(intent.target).to eq(medium)
    end

    it "returns nothing for a token that was tampered with" do
      token = described_class.mint(user: user, uploader_class: VideoUploader)

      expect(described_class.parse("#{token}x")).to be_nil
    end

    it "returns nothing for a token signed with another purpose" do
      token = Rails.application.message_verifier("something_else")
                   .generate({ user_id: user.id }, purpose: "something_else")

      expect(described_class.parse(token)).to be_nil
    end

    it "returns nothing once the token has expired" do
      token = travel_to(2.days.ago) do
        described_class.mint(user: user, uploader_class: VideoUploader)
      end

      expect(described_class.parse(token)).to be_nil
    end

    it "returns nothing when no token was sent" do
      expect(described_class.parse(nil)).to be_nil
      expect(described_class.parse("")).to be_nil
    end
  end

  describe "the target types it allows" do
    it "carries an ability for every one of them" do
      expect(described_class.target_classes.keys)
        .to match_array(UploadEndpointAuthorization::TARGET_ABILITIES.keys)
    end

    it "leaves a type outside the list unresolved" do
      token = described_class.mint(user: user, uploader_class: VideoUploader,
                                   target: create(:lecture))

      expect(described_class.parse(token)).to have_attributes(target_type: "Lecture",
                                                              target: nil)
    end
  end

  describe "a target that does not exist yet" do
    it "is rebuilt from the ids that decide who may create it" do
      assignment = create(:assignment, :with_lecture)
      intent = described_class.parse(
        described_class.mint(user: user, uploader_class: SubmissionUploader,
                             target: Submission.new(assignment: assignment))
      )

      expect(intent).to be_targeted
      expect(intent.action).to eq(:upload_manuscript)
      expect(intent.target).to have_attributes(class: Submission, id: nil,
                                               assignment_id: assignment.id)
    end

    # Any other action a form names would ask a weaker question.
    it "keeps a hand-in upload to the two actions that ask for a seat or a group" do
      assignment = create(:assignment, :with_lecture)
      mint = lambda do |action|
        described_class.parse(
          described_class.mint(user: user, uploader_class: SubmissionUploader,
                               target: Submission.new(assignment: assignment),
                               action: action)
        ).action
      end

      expect(mint.call(:upload_for_student)).to eq(:upload_for_student)
      expect(mint.call(:update)).to eq(:upload_manuscript)
    end

    it "is nothing at all once the schema has moved on" do
      intent = described_class.parse(
        described_class.mint(user: user, uploader_class: SubmissionUploader,
                             target: Submission.new)
      )
      allow(Submission).to receive(:new).and_raise(ActiveModel::UnknownAttributeError.new(
                                                     Submission.new, "gone_id"
                                                   ))

      expect(intent.target).to be_nil
    end
  end

  describe "#for_user?" do
    it "holds only for the user it was minted for" do
      intent = described_class.parse(
        described_class.mint(user: user, uploader_class: VideoUploader)
      )

      expect(intent).to be_for_user(user)
      expect(intent).not_to be_for_user(create(:confirmed_user))
      expect(intent).not_to be_for_user(nil)
    end
  end

  describe "#for_uploader?" do
    it "holds only for the uploader it was minted for" do
      intent = described_class.parse(
        described_class.mint(user: user, uploader_class: VideoUploader)
      )

      expect(intent).to be_for_uploader(VideoUploader)
      expect(intent).not_to be_for_uploader(PdfUploader)
    end
  end

  describe ".expired?" do
    it "tells a token that outlived its page from one that was never valid" do
      outlived = travel_to(2.days.ago) do
        described_class.mint(user: user, uploader_class: VideoUploader)
      end

      expect(described_class.expired?(outlived)).to be(true)
      expect(described_class.expired?("#{outlived}x")).to be(false)
      expect(described_class.expired?(
               described_class.mint(user: user, uploader_class: VideoUploader)
             )).to be(false)
      expect(described_class.expired?(nil)).to be(false)
    end
  end

  describe ".from_request" do
    it "reads the intent off the request header" do
      token = described_class.mint(user: user, uploader_class: VideoUploader)
      request = Rack::Request.new(Rack::MockRequest.env_for("/videos/upload",
                                                            "HTTP_X_UPLOAD_INTENT" => token))

      expect(described_class.from_request(request).user_id).to eq(user.id)
    end
  end
end
