require "rails_helper"

# A hand-in that reached the tutor by e-mail, put onto MaMpf for the student.
RSpec.describe("Assessment::HandInUploads", type: :request) do
  let(:teacher) { create(:confirmed_user) }
  let(:tutor) { create(:confirmed_user, locale: "en") }
  let(:student) { create(:confirmed_user) }
  # A team size makes the join ask for the team while the hand-in is new.
  let(:lecture) do
    create(:lecture, teacher: teacher, submission_grace_period: 0, submission_max_team_size: 2)
  end
  let(:tutorial) { create(:tutorial, :with_tutor_by_id, tutor_id: tutor.id, lecture: lecture) }
  let(:sheet) { create(:assignment, :expired, lecture: lecture) }
  let!(:row) do
    create(:assessment_participation, assessment: sheet.assessment, user: student,
                                      tutorial: tutorial)
  end
  let(:scanner) { instance_double(ClamavScanner) }
  let(:pdf) do
    Rack::Test::UploadedFile.new(File.join(SPEC_FILES, "manuscript.pdf"), "application/pdf")
  end

  before do
    create(:lecture_membership, lecture: lecture, user: student)
    create(:tutorial_membership, tutorial: tutorial, user: student)
    allow(MalwareScanGate).to receive(:scanner).and_return(scanner)
    allow(scanner).to receive(:scan).and_return(UploadScanResult.clean)
    allow(MalwareScanMetrics).to receive(:record_scan)
    sign_in tutor
  end

  # What the form's Uppy sends first: the file, through the upload endpoint,
  # under the intent the form was given.
  def cached_file(target: Submission.new(assignment: sheet, tutorial: tutorial))
    post("/submissions/upload",
         params: { file: pdf },
         headers: upload_intent_headers(SubmissionUploader, user: tutor, target: target,
                                                            action: :upload_for_student))
    expect(response).to have_http_status(:ok)
    response.body
  end

  def upload(manuscript)
    post(hand_in_upload_path(row, grading_scope_type: "tutorial"),
         params: { submission: { manuscript: manuscript } }, as: :turbo_stream)
  end

  it "makes the file a hand-in of the student, accepted, and redraws the row" do
    upload(cached_file)

    submission = Submission.sole
    expect(submission).to have_attributes(users: [student], tutorial: tutorial,
                                          accepted: true, uploaded_by: tutor)
    expect(submission.manuscript).to be_present
    expect(row.reload.submitted_at).to be_present
    # Only the row and the summary: points typed into other rows stay.
    expect(response.body).to include(%(target="points-participation-row-#{row.id}"))
    expect(response.body).to include('target="marking-summary"')
    expect(response.body).not_to include('target="marking-table"')
    expect(response.body).to include(
      I18n.t("assessment.grading_tutorial.hand_in_uploaded", name: student.tutorial_name,
                                                             locale: :en)
    )
  end

  # Whatever their e-mail settings: they did not do it themselves.
  it "tells every student on the hand-in by e-mail" do
    student.update!(email_for_submission_upload: false)

    expect { upload(cached_file) }
      .to have_enqueued_mail(NotificationMailer, :submission_uploaded_by_tutor_email)
      .with(params: hash_including(recipient: student, user: tutor), args: [])
  end

  # The bulk download names every file by this time.
  it "dates the file by the upload, so the bulk download can name it" do
    Timecop.freeze do
      upload(cached_file)

      submission = Submission.sole
      expect(submission.last_modification_by_users_at).to be_within(1.second).of(Time.current)
      expect(submission.filename_for_bulk_download).to include(Time.current.strftime("%F-%H%M"))
    end
  end

  it "keeps the points entered on a paper record" do
    row.update!(submitted_at: 2.days.ago, status: :reviewed, points_total: 7)

    upload(cached_file)

    expect(row.reload).to have_attributes(status: "reviewed", points_total: 7)
  end

  # The team formed with its code; nobody got the file up.
  it "puts the file onto a team that has none, keeping its members" do
    partner = create(:confirmed_user)
    partner_row = create(:assessment_participation, assessment: sheet.assessment,
                                                    user: partner, tutorial: tutorial)
    team = Submission.new(assignment: sheet, tutorial: tutorial)
    team.user_submission_joins.build(user: student)
    team.user_submission_joins.build(user: partner)
    team.save!

    upload(cached_file(target: team))

    expect(Submission.sole).to eq(team)
    expect(team.reload.manuscript).to be_present
    expect(team.users).to contain_exactly(student, partner)
    # The team's row speaks for the partner now.
    expect(response.body)
      .to include(%(action="remove" target="points-participation-row-#{partner_row.id}"))
  end

  # The student moved groups after forming the team in the old one.
  it "sends the tutor of the new group to the team's group" do
    old_group = create(:tutorial, lecture: lecture)
    team = Submission.new(assignment: sheet, tutorial: tutorial)
    team.user_submission_joins.build(user: student)
    team.save!
    # Formed in the old group before the move.
    team.update_columns(tutorial_id: old_group.id) # rubocop:disable Rails/SkipsModelValidations

    upload(cached_file)

    expect(response.body)
      .to include(I18n.t("assessment.grading_tutorial.hand_in_team_elsewhere", locale: :en))
    expect(team.reload.manuscript).to be_nil
  end

  it "asks for a file before saving" do
    upload("")

    expect(response).to have_http_status(:unprocessable_content)
    expect(response.body).to include(I18n.t("submission.no_correction_file", locale: :en))
    expect(Submission.count).to eq(0)
  end

  it "waits for the grace period to be over" do
    manuscript = cached_file
    sheet.update_columns(deadline: 1.day.from_now) # rubocop:disable Rails/SkipsModelValidations

    upload(manuscript)

    expect(response).to redirect_to(root_path)
    expect(Submission.count).to eq(0)
  end

  it "keeps the tutor of another group out" do
    manuscript = cached_file
    other = create(:confirmed_user)
    create(:tutorial, :with_tutor_by_id, tutor_id: other.id, lecture: lecture)
    sign_in other

    upload(manuscript)

    expect(response).to redirect_to(root_path)
    expect(Submission.count).to eq(0)
  end

  it "lets the lecture's teacher upload as well" do
    sign_in teacher
    post "/submissions/upload",
         params: { file: pdf },
         headers: upload_intent_headers(SubmissionUploader,
                                        user: teacher, action: :upload_for_student,
                                        target: Submission.new(assignment: sheet,
                                                               tutorial: tutorial))

    upload(response.body)

    expect(Submission.sole.users).to eq([student])
  end

  it "refuses where the student already handed in" do
    manuscript = cached_file
    upload(manuscript)

    upload(cached_file)

    expect(response.body)
      .to include(I18n.t("assessment.grading_tutorial.hand_in_exists", locale: :en))
    expect(Submission.count).to eq(1)
  end

  # Another tutor's upload landed between the form and the save.
  # Another tutor's upload finished while this one waited for the row lock.
  it "refuses a second hand-in that arrives meanwhile" do
    manuscript = cached_file
    first = cached_file
    allow(Assessment::Participation).to receive(:find).and_return(row)
    allow(row).to receive(:lock!) do
      Submission.create!(assignment: sheet, tutorial: tutorial, manuscript: first,
                         user_submission_joins: [UserSubmissionJoin.new(user: student)])
      row
    end

    upload(manuscript)

    expect(response.body)
      .to include(I18n.t("assessment.grading_tutorial.hand_in_exists", locale: :en))
    expect(Submission.count).to eq(1)
  end

  it "refuses for somebody who has left the lecture" do
    manuscript = cached_file
    LectureMembership.find_by(user: student, lecture: lecture).exclude!(by: student)

    upload(manuscript)

    expect(response.body)
      .to include(I18n.t("assessment.grading_tutorial.hand_in_upload_refused", locale: :en))
    expect(Submission.count).to eq(0)
  end

  it "opens the form in the cell and closes it again" do
    get new_hand_in_upload_path(row, grading_scope_type: "tutorial"), as: :turbo_stream

    expect(response.body).to include("hand-in-upload-#{row.id}")
    expect(response.body).to include("uppy-upload")

    get cancel_hand_in_upload_path(row, grading_scope_type: "tutorial"), as: :turbo_stream

    expect(response.body).not_to include("uppy-upload")
    expect(response.body)
      .to include(I18n.t("assessment.grading_tutorial.upload_hand_in", locale: :en))
  end
end
