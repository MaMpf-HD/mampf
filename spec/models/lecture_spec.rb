require "rails_helper"

RSpec.describe(Lecture, type: :model) do
  describe "Rosters::Rosterable" do
    it_behaves_like "a rosterable model"
  end

  it "has a valid factory" do
    expect(FactoryBot.build(:lecture)).to be_valid
  end

  describe "lecture home page content" do
    let(:lecture) { create(:lecture) }

    describe "#home_content?" do
      it "is false when neither intro nor attachment is set" do
        expect(lecture.home_content?).to be(false)
      end

      it "is true with intro text" do
        lecture.home_intro = "<div>Welcome</div>"
        expect(lecture.home_content?).to be(true)
      end

      it "is true with an attachment" do
        attach_home_pdf(lecture)
        expect(lecture.home_content?).to be(true)
      end

      it "is false for blank trix wrapper markup" do
        ["<div><br></div>", "<br>", "<div></div>", "&nbsp;"].each do |blank|
          lecture.home_intro = blank
          expect(lecture.home_content?)
            .to(be(false), "expected #{blank} to count as blank")
        end
      end

      it "is still true for real text, latex included" do
        lecture.home_intro = "<div>Welcome, we study $x^2$</div>"
        expect(lecture.home_content?).to be(true)
      end
    end

    describe "#home_attachment_filename" do
      it "returns nil without an attachment" do
        expect(lecture.home_attachment_filename).to be_nil
      end

      it "returns the uploaded filename" do
        attach_home_pdf(lecture, "%PDF-1.4 demo", "seminar.pdf").save!
        expect(lecture.reload.home_attachment_filename).to eq("seminar.pdf")
      end
    end

    describe "home_attachment validation" do
      it "accepts a pdf" do
        attach_home_pdf(lecture)
        expect(lecture).to be_valid
      end

      it "rejects a non-pdf (content-sniffed, not by extension)" do
        attach_home_pdf(lecture, "just some text", "program.pdf")
        expect(lecture).to be_invalid
      end
    end
  end

  # Test validations  -- SOME ARE MISSING

  it "is invalid without a course" do
    lecture = FactoryBot.build(:lecture, course: nil)
    expect(lecture).to be_invalid
  end
  it "is invalid without a teacher" do
    lecture = FactoryBot.build(:lecture, teacher: nil)
    expect(lecture).to be_invalid
  end
  it "is invalid if duplicate combination of course, teacher and term" do
    course = FactoryBot.create(:course)
    teacher = FactoryBot.create(:confirmed_user)
    term = FactoryBot.create(:term)
    FactoryBot.create(:lecture, course: course, teacher: teacher, term: term)
    lecture = FactoryBot.build(:lecture, course: course, teacher: teacher,
                                         term: term)
    expect(lecture).to be_invalid
  end

  # Test traits

  describe "lecture with organizational stuff" do
    before :each do
      @lecture = FactoryBot.build(:lecture, :with_organizational_stuff)
    end
    it "has a valid factory" do
      expect(@lecture).to be_valid
    end
    it "has organizational flag set to true" do
      expect(@lecture.organizational).to be(true)
    end
    it "has an organizational concept" do
      expect(@lecture.organizational_concept).to be_truthy
    end
  end
  describe "lecture which is released for all" do
    before :each do
      @lecture = FactoryBot.build(:lecture, :released_for_all)
    end
    it "has a valid factory" do
      expect(@lecture).to be_valid
    end
    it "is released for all" do
      expect(@lecture.released).to eq("all")
    end
  end
  describe "term independent lecture" do
    before :each do
      @lecture = FactoryBot.build(:lecture, :term_independent)
    end
    it "has a valid factory" do
      expect(@lecture).to be_valid
    end
    it "has no associated term" do
      expect(@lecture.term).to be_nil
    end
  end
  describe "with table of contents" do
    before :each do
      @lecture = FactoryBot.build(:lecture, :with_toc)
    end
    it "has 3 chapters" do
      expect(@lecture.chapters.size).to eq(3)
    end
    it "has 3 sections in each chapter" do
      expect(@lecture.chapters.map { |c| c.sections.size }).to eq([3, 3, 3])
    end
  end
  describe "with sparse table of contents" do
    before :each do
      @lecture = FactoryBot.build(:lecture, :with_sparse_toc)
    end
    it "has one chapter" do
      expect(@lecture.chapters.size).to eq(1)
    end
    it "has one sections in each chapter" do
      expect(@lecture.chapters.map { |c| c.sections.size }).to eq([1])
    end
  end

  describe "#graders_with_inheritance" do
    let(:lecture) { create(:lecture) }
    let(:lecture_editor) { create(:confirmed_user) }
    let(:module_editor) { create(:confirmed_user) }

    before do
      lecture.editors << lecture_editor
      lecture.course.editors << module_editor
    end

    it "lists the teacher and the editors of lecture and module" do
      expect(lecture.graders_with_inheritance)
        .to contain_exactly(lecture.teacher, lecture_editor, module_editor)
    end
  end

  describe ".preload_editors" do
    let(:user) { create(:confirmed_user) }

    it "lets can_edit? answer for all lectures without further queries" do
      edited = create(:lecture)
      edited.editors << user
      course_edited = create(:lecture)
      course_edited.course.editors << user
      lectures = Lecture.where(id: [edited.id, course_edited.id, create(:lecture).id]).to_a

      described_class.preload_editors(lectures)
      queries = 0
      counter = ->(*, payload) { queries += 1 unless payload[:name] == "SCHEMA" }
      editable = ActiveSupport::Notifications.subscribed(counter, "sql.active_record") do
        lectures.select { |lecture| user.can_edit?(lecture) }
      end

      expect(editable).to contain_exactly(edited, course_edited)
      expect(queries).to eq(0)
    end
  end

  describe "a practical course" do
    let(:lecture) { create(:lecture, sort: "practical") }

    it "is a lecture under its own name" do
      expect(lecture).to be_valid
      expect(lecture.seminar?).to be(false)
      expect(I18n.with_locale(:de) { lecture.sort_localized }).to eq("Praktikum")
      expect(I18n.with_locale(:en) { lecture.title }).to start_with("(P) ")
    end
  end

  describe "#script?" do
    let(:lecture) { create(:lecture) }
    let(:user) { create(:confirmed_user) }

    def import_medium(sort)
      medium = create(:lecture_medium, :released, sort: sort)
      create(:import, teachable: lecture, medium: medium)
    end

    it "is true for an imported script" do
      import_medium("Script")
      expect(lecture.script?(user)).to be(true)
    end

    it "is false for imported exercises only" do
      import_medium("Exercise")
      expect(lecture.script?(user)).to be(false)
    end
  end

  describe "#stale?" do
    context "when there is no active term" do
      it "returns false" do
        lecture = FactoryBot.build(:lecture)
        expect(lecture.stale?).to be(false)
      end
    end

    context "when there is an active term" do
      let(:year) { 2024 }

      before(:each) do
        FactoryBot.create(:term, :summer, :active, year: year)
      end

      context "and there is no term associated with the lecture" do
        it "returns true" do
          lecture = FactoryBot.build(:lecture, :term_independent)
          expect(lecture.stale?).to be(true)
        end
      end

      context "and the lecture term begin date is before the active term" \
              "begin date minus 1 year" do
        let(:lecture_term) { FactoryBot.build(:term, :summer, year: year - 1) }

        it "returns true" do
          lecture = FactoryBot.build(:lecture, term: lecture_term)
          expect(lecture.stale?).to be(true)
        end
      end

      context "when the lecture term begin date is not older than the" \
              "active term begin date minus 1 year" do
        let(:lecture_term) { FactoryBot.build(:term, :winter, year: year - 1) }

        it "returns false" do
          lecture = FactoryBot.build(:lecture, term: lecture_term)
          expect(lecture.stale?).to be(false)
        end
      end
    end
  end

  describe "#roster_managed?" do
    let(:lecture) { create(:lecture) }
    let(:user) { create(:confirmed_user) }

    it "returns true if any tutorial has memberships" do
      tutorial = create(:tutorial, lecture: lecture, skip_campaigns: true,
                                   self_materialization_mode: "add_and_remove")
      create(:tutorial, lecture: lecture, skip_campaigns: false)
      create(:tutorial_membership, tutorial: tutorial, user: user)
      expect(lecture.roster_managed?).to eq(true)
    end

    it "returns true if any tutorial has registration items" do
      tutorial = create(:tutorial, lecture: lecture)
      create(:tutorial, lecture: lecture)
      campaign = create(:registration_campaign, campaignable: lecture)
      create(:registration_item,
             registration_campaign: campaign,
             registerable: tutorial)

      expect(lecture.roster_managed?).to eq(true)
    end

    it "returns true if any tutorial has self_materialization_mode enabled" do
      create(:tutorial, lecture: lecture, self_materialization_mode: "add_and_remove")
      expect(lecture.roster_managed?).to eq(true)
    end

    it "returns false if no tutorials meet any condition" do
      create(:tutorial, lecture: lecture, self_materialization_mode: "disabled")
      expect(lecture.roster_managed?).to eq(false)
    end
  end

  describe "#active_voucher_of_role" do
    let(:lecture) { FactoryBot.create(:lecture) }
    let(:role) { :tutor }

    context "when there is an active voucher of the specified role" do
      let!(:active_voucher) do
        FactoryBot.create(:voucher, role: role, lecture: lecture)
      end

      it "returns the voucher" do
        expect(lecture.active_voucher_of_role(role)).to eq(active_voucher)
      end
    end

    context "when there is no active voucher of the specified role" do
      let!(:inactive_voucher) do
        FactoryBot.create(:voucher, :expired, role: role, lecture: lecture)
      end

      it "returns nil" do
        expect(lecture.active_voucher_of_role(role)).to be(nil)
      end
    end
  end

  # Test methods -- NEEDS TO BE REFACTORED

  # describe '#tags' do
  #   it 'returns the correct tags for the lecture' do
  #     tags = FactoryBot.create_list(:tag, 3)
  #     course = FactoryBot.create(:course, tags: tags)
  #     additional_tags = FactoryBot.create_list(:tag, 2)
  #     disabled_tags = [tags[0], tags[1]]
  #     lecture = FactoryBot.create(:lecture, course: course,
  #                                           additional_tags: additional_tags,
  #                                           disabled_tags: disabled_tags)
  #     expect(lecture.tags).to match_array([tags[2], additional_tags[0],
  #                                          additional_tags[1]])
  #   end
  # end
  # describe '#sections' do
  #   it 'returns the correct sections' do
  #     lecture = FactoryBot.build(:lecture)
  #     first_chapter = FactoryBot.create(:chapter, :with_sections,
  #                                       lecture: lecture)
  #     second_chapter = FactoryBot.create(:chapter, :with_sections,
  #                                        lecture: lecture)
  #     sections = first_chapter.sections + second_chapter.sections
  #     expect(lecture.sections.to_a).to match_array(sections)
  #   end
  # end
  # describe '#to_label' do
  #   it 'returns the correct label' do
  #     course = FactoryBot.create(:course, title: 'Usual bs')
  #     term =   FactoryBot.create(:term)
  #     lecture = FactoryBot.build(:lecture, course: course, term: term)
  #     expect(lecture.to_label).to eq('Usual bs, ' + term.to_label)
  #   end
  # end
  # describe '#short_title' do
  #   it 'returns the correct short_title' do
  #     course = FactoryBot.create(:course, short_title: 'bs')
  #     term =   FactoryBot.create(:term)
  #     lecture = FactoryBot.build(:lecture, course: course, term: term)
  #     expect(lecture.short_title).to eq('bs ' + term.to_label_short)
  #   end
  # end
  # describe '#title' do
  #   it 'returns the correct title' do
  #     course = FactoryBot.create(:course, title: 'Usual bs')
  #     term =   FactoryBot.create(:term)
  #     lecture = FactoryBot.build(:lecture, course: course, term: term)
  #     expect(lecture.title).to eq('Usual bs, ' + term.to_label)
  #   end
  # end
  # describe '#term_teacher_info' do
  #   it 'returns the correct information' do
  #     term =   FactoryBot.create(:term)
  #     teacher = FactoryBot.create(:user, name: 'Luke Skywalker')
  #     lecture = FactoryBot.build(:lecture, teacher: teacher, term: term)
  #     expect(lecture.term_teacher_info).to eq(term.to_label +
  #                                               ', Luke Skywalker')
  #   end
  # end
  # describe '#description' do
  #   it 'returns the correct description' do
  #     course = FactoryBot.create(:course, title: 'Usual bs')
  #     term =   FactoryBot.create(:term)
  #     lecture = FactoryBot.build(:lecture, course: course, term: term)
  #     expect(lecture.description).to eq({ general: 'Usual bs, ' +
  #                                                     term.to_label })
  #   end
  # end

  describe "Registration::Campaignable" do
    let(:lecture) { FactoryBot.create(:lecture) }

    it "has many registration_campaigns" do
      expect(lecture).to respond_to(:registration_campaigns)
    end

    it "can create a registration_campaign" do
      campaign = lecture.registration_campaigns.create(
        description: "Test Campaign",
        allocation_mode: :first_come_first_served,
        status: :draft,
        registration_deadline: 1.week.from_now
      )

      expect(campaign).to be_persisted
      expect(campaign.campaignable).to eq(lecture)
    end
  end

  describe "#ensure_roster_membership!" do
    let(:lecture) { create(:lecture) }
    let(:users) { create_list(:confirmed_user, 3) }

    it "adds users to the roster" do
      expect do
        lecture.ensure_roster_membership!(users.map(&:id))
      end.to change(LectureMembership, :count).by(3)

      expect(lecture.members).to include(*users)
    end

    it "respects idempotency (does not duplicate or screw up)" do
      lecture.ensure_roster_membership!([users.first.id])

      expect do
        lecture.ensure_roster_membership!(users.map(&:id))
      end.to change(LectureMembership, :count).by(2) # Only 2 new ones

      expect(lecture.members).to include(*users)
      expect(LectureMembership.where(lecture: lecture, user: users.first).count).to eq(1)
    end

    it "takes back those who had left, with their bookmark" do
      create(:lecture_membership, lecture: lecture, user: users.first).exclude!

      expect do
        lecture.ensure_roster_membership!([users.first.id])
      end.not_to change(LectureMembership, :count)

      expect(lecture.members).to include(users.first)
      expect(lecture.users).to include(users.first)
    end

    it "bookmarks the lecture for roster members" do
      expect do
        lecture.ensure_roster_membership!(users.map(&:id))
      end.to change(LectureBookmark, :count).by(3)

      expect(lecture.users).to include(*users)
    end

    it "keeps existing bookmarks intact" do
      create(:lecture_bookmark, user: users.first, lecture: lecture)

      expect do
        lecture.ensure_roster_membership!(users.map(&:id))
      end.to change(LectureBookmark, :count).by(2) # Only 2 new ones

      expect(LectureBookmark.where(lecture: lecture, user: users.first).count)
        .to eq(1)
    end

    it "fires LectureMembership callbacks (creates performance records)" do
      lecture.ensure_roster_membership!(users.map(&:id))

      expect(StudentPerformance::Record.where(lecture: lecture).count)
        .to eq(3)
    end

    it "seeds existing achievement participations for new roster members" do
      achievement = create(:achievement, lecture: lecture)

      expect do
        lecture.ensure_roster_membership!(users.map(&:id))
      end.to change(achievement.assessment.assessment_participations, :count)
        .by(3)
    end
  end

  # The Groups tab counts these people by study program; the Participants tab
  # shows only the enrolled among them.
  describe "#students" do
    let(:lecture) { create(:lecture) }
    let(:enrolled) { create(:confirmed_user) }
    let(:on_waitlist) { create(:confirmed_user) }
    let(:registered) { create(:confirmed_user) }
    let(:rejected) { create(:confirmed_user) }
    let(:bookmarked) { create(:confirmed_user) }

    before do
      create(:lecture_membership, lecture: lecture, user: enrolled)
      create(:cohort, context: lecture, propagate_to_lecture: false)
        .add_user_to_roster!(on_waitlist)
      campaign = create(:registration_campaign, campaignable: lecture)
      item = create(:registration_item, registration_campaign: campaign,
                                        registerable: create(:tutorial, lecture: lecture))
      campaign.update!(status: :open)
      create(:registration_user_registration, :confirmed, registration_campaign: campaign,
                                                          registration_item: item,
                                                          user: registered)
      create(:registration_user_registration, :rejected, registration_campaign: campaign,
                                                         registration_item: item,
                                                         user: rejected)
      create(:lecture_bookmark, lecture: lecture, user: bookmarked)
      exam_campaign = create(:exam, lecture: lecture).registration_campaign
      exam_campaign.update!(status: :open) if exam_campaign.draft?
      create(:registration_user_registration, :confirmed,
             registration_campaign: exam_campaign,
             registration_item: exam_campaign.registration_items.first,
             user: create(:confirmed_user))
    end

    it "holds the enrolled, group members and running registrations, each once" do
      enrolled_member = create(:tutorial, lecture: lecture)
      enrolled_member.add_user_to_roster!(enrolled)

      expect(lecture.students).to contain_exactly(enrolled, on_waitlist, registered)
    end
  end

  describe "#readmission_groups" do
    it "returns the tutorials and the cohorts with enrollment" do
      lecture = create(:lecture)
      tutorial = create(:tutorial, lecture: lecture)
      repeaters = create(:cohort, context: lecture, propagate_to_lecture: true)
      create(:cohort, context: lecture, propagate_to_lecture: false)

      expect(lecture.readmission_groups).to eq([tutorial, repeaters])
    end

    it "returns a seminar's talks" do
      seminar = create(:lecture, :is_seminar)
      talk = create(:talk, lecture: seminar)

      expect(seminar.readmission_groups).to eq([talk])
    end
  end

  describe "#registration_mail_recipients" do
    let(:lecture) { create(:lecture, :released_for_all) }
    let(:users) { create_list(:confirmed_user, 3) }
    let(:campaign) do
      create(:registration_campaign, :open, :first_come_first_served,
             campaignable: lecture)
    end
    let(:users) { create_list(:confirmed_user, 3) }

    it "includes campaign registrants with pending or confirmed status" do
      pending_user = create(:confirmed_user)
      confirmed_user = create(:confirmed_user)
      rejected_user = create(:confirmed_user)
      create(:registration_user_registration,
             registration_campaign: campaign, user: pending_user)
      create(:registration_user_registration, :confirmed,
             registration_campaign: campaign, user: confirmed_user)
      create(:registration_user_registration, :rejected,
             registration_campaign: campaign, user: rejected_user)

      recipients = lecture.registration_mail_recipients

      expect(recipients).to include(pending_user, confirmed_user)
      expect(recipients).not_to include(rejected_user)
    end

    it "includes roster members" do
      member = create(:confirmed_user)
      create(:lecture_membership, lecture: lecture, user: member)

      expect(lecture.registration_mail_recipients).to include(member)
    end

    it "deduplicates users who are both registered and on the roster" do
      user = create(:confirmed_user)
      create(:registration_user_registration, :confirmed,
             registration_campaign: campaign, user: user)
      create(:lecture_membership, lecture: lecture, user: user)

      expect(lecture.registration_mail_recipients.count).to eq(1)
    end

    it "leaves out a completed group campaign's registrant off the roster" do
      completed = create(:registration_campaign, :completed, campaignable: lecture)
      departed = create(:confirmed_user)
      create(:registration_user_registration, :confirmed,
             registration_campaign: completed, user: departed,
             registration_item: completed.registration_items.first)

      expect(lecture.registration_mail_recipients).not_to include(departed)
    end

    it "includes the members of the lecture's cohorts, also those off the roster" do
      cohort = create(:cohort, context: lecture, propagate_to_lecture: false)
      member = create(:confirmed_user)
      create(:cohort_membership, cohort: cohort, user: member)

      expect(lecture.registration_mail_recipients).to include(member)
    end

    it "does not include registrants of other lectures" do
      other_campaign = create(:registration_campaign, :open,
                              :first_come_first_served)
      stranger = create(:confirmed_user)
      create(:registration_user_registration,
             registration_campaign: other_campaign, user: stranger)

      expect(lecture.registration_mail_recipients).not_to include(stranger)
    end
  end

  describe "#supported_assessable_types" do
    it "returns assignments for regular lectures" do
      lecture = create(:lecture, sort: "lecture")
      expect(lecture.supported_assessable_types).to eq(["Assignment"])
    end

    it "returns talks for seminars" do
      lecture = create(:lecture, sort: "seminar")
      expect(lecture.supported_assessable_types).to eq(["Talk"])
    end
  end

  describe "#submission_deletion_date callbacks" do
    it "initializes submission_deletion_date from default when not set" do
      lecture = create(:lecture)
      expect(lecture.submission_deletion_date).to be_present
      expect(lecture.submission_deletion_date).to be_a(Date)
    end

    it "keeps an explicitly set submission_deletion_date" do
      date = 1.year.from_now.to_date
      lecture = create(:lecture, submission_deletion_date: date)
      expect(lecture.submission_deletion_date).to eq(date)
    end

    it "initializes it even when validations are skipped" do
      lecture = build(:lecture)
      expect { lecture.save(validate: false) }.not_to raise_error
      expect(lecture.reload.submission_deletion_date).to be_present
    end

    it "fans out submission_deletion_date changes to assignments" do
      lecture = create(:lecture,
                       submission_deletion_date: 6.months.from_now.to_date)
      a1 = create(:assignment, lecture: lecture, deadline: 1.week.from_now)
      a2 = create(:assignment, lecture: lecture, deadline: 2.weeks.from_now)

      new_date = 1.year.from_now.to_date
      lecture.update!(submission_deletion_date: new_date)

      expect(a1.reload.deletion_date).to eq(new_date)
      expect(a2.reload.deletion_date).to eq(new_date)
    end

    it "does not fan out when unrelated attributes change" do
      original_date = 6.months.from_now.to_date
      lecture = create(:lecture, submission_deletion_date: original_date)
      a1 = create(:assignment, lecture: lecture, deadline: 1.week.from_now)

      lecture.update!(passphrase: "new-passphrase")

      expect(a1.reload.deletion_date).to eq(original_date)
    end
  end

  # Nothing about eligibility holds while sheets can still be added, so the
  # lecture carries the statement that they cannot.
  describe "#assignments_complete" do
    let(:lecture) { FactoryBot.create(:lecture) }

    it "is not said for a lecture nobody has said it for" do
      expect(lecture.assignments_complete?).to be(false)
    end

    it "keeps the moment it was said" do
      lecture.update!(assignments_complete: true)

      expect(lecture.assignments_complete?).to be(true)
      expect(lecture.assignments_complete_at).to be_present
    end

    it "takes it back" do
      lecture.update!(assignments_complete: true)
      lecture.update!(assignments_complete: false)

      expect(lecture.assignments_complete?).to be(false)
      expect(lecture.assignments_complete_at).to be_nil
    end

    # Otherwise every unrelated save would mark every decision in the lecture
    # for reconciliation.
    it "does not move the moment when the same thing is said again" do
      lecture.update!(assignments_complete: true)
      said_at = lecture.assignments_complete_at

      lecture.update!(assignments_complete: "1")

      expect(lecture.reload.assignments_complete_at).to eq(said_at)
    end

    it "recomputes the records, so the decisions before it read as outdated" do
      user = FactoryBot.create(:confirmed_user)
      FactoryBot.create(:lecture_membership, lecture: lecture, user: user)
      record = lecture.student_performance_records.find_by(user: user)
      before = record.computed_at

      lecture.update!(assignments_complete: true)

      expect(record.reload.computed_at).to be > before
    end
  end

  describe "#tests_in_points_total" do
    let(:lecture) { FactoryBot.create(:lecture) }
    let!(:sheet) { FactoryBot.create(:assignment, lecture: lecture) }
    let!(:written_test) { FactoryBot.create(:assignment, lecture: lecture, kind: :test) }

    it "counts the tests unless the lecture says otherwise" do
      expect(lecture.tests_in_points_total?).to be(true)
      expect(lecture.assignments_in_points_total)
        .to contain_exactly(sheet, written_test)
    end

    it "leaves the tests out once the lecture keeps them apart" do
      lecture.update!(tests_in_points_total: false)

      expect(lecture.assignments_in_points_total).to contain_exactly(sheet)
      expect(lecture.tests_kept_apart?).to be(true)
    end

    it "keeps nothing apart while the tests count, or where there is no test" do
      without_tests = FactoryBot.create(:lecture, tests_in_points_total: false)

      expect(lecture.tests_kept_apart?).to be(false)
      expect(without_tests.tests_kept_apart?).to be(false)
    end

    it "recomputes the records, so the decisions before it read as outdated" do
      user = FactoryBot.create(:confirmed_user)
      FactoryBot.create(:lecture_membership, lecture: lecture, user: user)
      record = lecture.student_performance_records.find_by(user: user)
      before = record.computed_at

      lecture.update!(tests_in_points_total: false)

      expect(record.reload.computed_at).to be > before
    end

    it "leaves the records alone on a save that changes neither statement" do
      user = FactoryBot.create(:confirmed_user)
      FactoryBot.create(:lecture_membership, lecture: lecture, user: user)
      record = lecture.student_performance_records.find_by(user: user)
      before = record.computed_at

      lecture.update!(submission_grace_period: 30)

      expect(record.reload.computed_at).to eq(before)
    end
  end

  describe "#reset_computed_certifications!" do
    let(:lecture) do
      create(:lecture, :with_organizational_stuff, uses_exam_eligibility: true)
    end
    let!(:computed) { create(:student_performance_certification, :passed, lecture: lecture) }
    let!(:manual) do
      create(:student_performance_certification, :failed, :manual, lecture: lecture)
    end

    it "drops the computed decisions, keeps the manual ones and counts them" do
      expect(lecture.reset_computed_certifications!).to eq(1)
      expect(StudentPerformance::Certification.where(lecture: lecture))
        .to contain_exactly(manual)
    end

    # A reset withdraws what the rule decided, for everybody alike: a return
    # must not bring back an admission the rule no longer backs.
    # The count is the one the eligibility page showed, which leaves them out.
    it "drops the computed decision of someone who has left too, without counting it" do
      former = create(:confirmed_user)
      create(:lecture_membership, lecture: lecture, user: former).exclude!(by: former)
      create(:student_performance_certification, :passed, lecture: lecture, user: former)

      expect(lecture.reset_computed_certifications!).to eq(1)
      expect(StudentPerformance::Certification.where(lecture: lecture))
        .to contain_exactly(manual)
    end

    it "drops nothing while a running registration asks for the decisions" do
      create(:registration_policy, :student_performance,
             config: { "lecture_ids" => [lecture.id.to_s] })

      expect(lecture.reset_computed_certifications!).to be_nil
      expect(StudentPerformance::Certification.where(lecture: lecture))
        .to contain_exactly(computed, manual)
    end
  end

  describe "disabling uses_exam_eligibility" do
    let(:lecture) do
      create(:lecture, :with_organizational_stuff, uses_exam_eligibility: true)
    end

    it "is allowed when no dependent data exists" do
      expect(lecture.update(uses_exam_eligibility: false)).to be(true)
    end

    # A rule and its certifications are a record of what happened. Disabling
    # hides them from the interface without deleting anything, and neither can
    # decide about a student on its own — so neither stands in the way.
    it "is allowed with an existing rule, which is kept" do
      rule = create(:student_performance_rule, lecture: lecture)

      expect(lecture.update(uses_exam_eligibility: false)).to be(true)
      expect(rule.reload).to be_persisted
    end

    it "is allowed with existing certifications, which are kept" do
      user = create(:confirmed_user)
      create(:lecture_membership, user: user, lecture: lecture)
      cert = create(:student_performance_certification, :passed,
                    lecture: lecture, user: user,
                    certified_by: create(:confirmed_user))

      expect(lecture.update(uses_exam_eligibility: false)).to be(true)
      expect(cert.reload).to be_passed
    end

    it "is blocked by a policy referencing the lecture" do
      policy = create(:registration_policy, :student_performance,
                      config: { "lecture_ids" => [lecture.id.to_s] })

      expect(lecture.update(uses_exam_eligibility: false)).to be(false)
      expect(lecture.errors[:uses_exam_eligibility].first)
        .to include(policy.registration_campaign.campaignable.title)
    end

    it "is blocked by a policy using the legacy lecture_id config" do
      create(:registration_policy, :student_performance,
             config: { "lecture_id" => lecture.id })

      expect(lecture.update(uses_exam_eligibility: false)).to be(false)
      expect(lecture.errors[:uses_exam_eligibility]).to be_present
    end

    it "is not blocked by a policy referencing a different lecture" do
      other = create(:lecture, :with_organizational_stuff)
      create(:registration_policy, :student_performance,
             config: { "lecture_id" => other.id })

      expect(lecture.update(uses_exam_eligibility: false)).to be(true)
    end

    it "is not blocked by a policy whose campaign has completed" do
      policy = create(:registration_policy, :student_performance,
                      config: { "lecture_ids" => [lecture.id.to_s] })
      policy.registration_campaign.update!(status: :completed)

      expect(lecture.update(uses_exam_eligibility: false)).to be(true)
    end

    it "is blocked by a policy whose campaign has only closed" do
      policy = create(:registration_policy, :student_performance,
                      config: { "lecture_ids" => [lecture.id.to_s] })
      policy.registration_campaign.update!(status: :closed)

      expect(lecture.update(uses_exam_eligibility: false)).to be(false)
    end
  end

  describe "#open_exam_registration_for" do
    let(:student) { create(:confirmed_user) }
    let(:lecture) { create(:lecture, :released_for_all) }
    let(:exam) { create(:exam, :with_date, lecture: lecture) }

    it "finds an exam campaign that is still open" do
      exam.registration_campaign.update!(status: :open)

      expect(lecture.open_exam_registration_for(student))
        .to eq(exam.registration_campaign)
    end

    it "ignores a campaign that has not been opened yet" do
      expect(lecture.open_exam_registration_for(student)).to be_nil
    end

    it "ignores a campaign for anything but an exam" do
      create(:registration_campaign, :open, campaignable: lecture)

      expect(lecture.open_exam_registration_for(student)).to be_nil
    end

    it "ignores a campaign the student has already answered" do
      campaign = exam.registration_campaign
      campaign.update!(status: :open)
      create(:registration_user_registration,
             user: student,
             registration_campaign: campaign,
             registration_item: campaign.registration_items.first)

      expect(lecture.open_exam_registration_for(student)).to be_nil
    end
  end

  describe "#deletion_blockers" do
    let(:lecture) { create(:lecture_with_sparse_toc) }

    it "is empty and the lecture deletable without lessons and media" do
      expect(lecture.deletion_blockers).to be_empty
      expect(lecture).to be_deletable
    end

    it "counts the lessons and media that block the deletion" do
      create_list(:valid_lesson, 2, lecture: lecture)
      create(:lecture_medium, teachable: lecture)

      expect(lecture.deletion_blockers).to eq(lessons: 2, media: 1)
      expect(lecture).not_to be_deletable
    end

    it "lets a seminar with talks but without media be deleted" do
      seminar = create(:seminar)
      create(:talk, lecture: seminar)

      expect(seminar).to be_deletable
    end

    it "counts the media of a seminar's talks" do
      seminar = create(:seminar)
      create(:talk_medium, teachable: create(:talk, lecture: seminar))

      expect(seminar.deletion_blockers).to eq(talk_media: 1)
      expect(seminar).not_to be_deletable
    end
  end
end
