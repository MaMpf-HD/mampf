require "rails_helper"

RSpec.describe("Assessment::Assessments", type: :request) do
  let(:teacher) { create(:confirmed_user) }
  let(:editor) { create(:confirmed_user) }
  let(:student) { create(:confirmed_user) }
  let(:lecture) { create(:lecture, teacher: teacher, editors: [editor]) }

  describe "GET /assessment/assessments" do
    context "with lecture_id parameter" do
      context "as a teacher" do
        before { sign_in teacher }

        it "returns http success" do
          get assessment_assessments_path(lecture_id: lecture.id)
          expect(response).to have_http_status(:success)
        end

        it "displays assessments" do
          create(:valid_assignment, lecture: lecture, title: "Test Assignment")
          get assessment_assessments_path(lecture_id: lecture.id)
          expect(response.body).to include("Test Assignment")
        end

        it "separates assessments with and without assessment records" do
          create(:valid_assignment, lecture: lecture, title: "With Assessment")
          assignment2 = create(:valid_assignment, lecture: lecture, title: "Without Assessment")
          assignment2.assessment&.destroy

          get assessment_assessments_path(lecture_id: lecture.id)
          expect(response.body).to include("With Assessment")
          expect(response.body).to include("Without Assessment")
        end

        context "with a seminar" do
          let(:seminar) { create(:seminar, teacher: teacher, editors: [editor]) }

          it "displays talks instead of assignments" do
            talk = create(:talk, lecture: seminar, title: "Test Talk")
            create(:speaker_talk_join, talk: talk)
            get assessment_assessments_path(lecture_id: seminar.id)
            expect(response.body).to include("Test Talk")
          end
        end
      end

      context "as an editor" do
        before { sign_in editor }

        it "returns http success" do
          get assessment_assessments_path(lecture_id: lecture.id)
          expect(response).to have_http_status(:success)
        end
      end

      context "as a student" do
        before { sign_in student }

        it "redirects to root (unauthorized)" do
          get assessment_assessments_path(lecture_id: lecture.id)
          expect(response).to redirect_to(root_path)
        end
      end

      context "when lecture does not exist" do
        before { sign_in teacher }

        it "redirects to root" do
          get assessment_assessments_path(lecture_id: 99_999)
          expect(response).to redirect_to(root_path)
        end
      end
    end
  end

  describe "GET /assessment/assessments/:id" do
    let!(:assignment) { create(:valid_assignment, lecture: lecture, title: "Test Assignment") }
    let!(:assessment) { assignment.assessment }

    context "as a teacher" do
      before { sign_in teacher }

      it "renders turbo_stream" do
        get assessment_assessment_path(assessment.id),
            params: { assessable_type: "Assignment", assessable_id: assignment.id },
            as: :turbo_stream
        expect(response).to have_http_status(:success)
        expect(response.media_type).to eq(Mime[:turbo_stream])
        expect(response.body).to include("assessments_container")
      end

      it "points the exercise medium to where it is created" do
        get assessment_assessment_path(assessment.id),
            params: { assessable_type: "Assignment", assessable_id: assignment.id },
            headers: { "Turbo-Frame" => "assessment-assessments-frame" }

        link = Nokogiri::HTML(response.body).at_css(
          "a[href='#{edit_lecture_path(lecture, tab: "content")}']"
        )
        expect(link&.text).to eq(I18n.t("assessment.exercise_medium_hint.link"))
        expect(response.body).to include(I18n.t("assessment.exercise_medium_hint.empty"))
      end

      it "answers a frame request with the dashboard itself" do
        get assessment_assessment_path(assessment.id),
            params: { assessable_type: "Assignment", assessable_id: assignment.id },
            headers: { "Turbo-Frame" => "assessment-assessments-frame" }

        expect(response).to have_http_status(:success)
        expect(response.body).to include("assessment-assessments-frame")
        expect(response.body).to include("Test Assignment")
      end

      it "sends a talk's dashboard to the seminar's table" do
        seminar = create(:lecture, :is_seminar, teacher: teacher)
        # A fixed title: the factory's random one may carry an apostrophe,
        # which the page escapes.
        talk = create(:talk, lecture: seminar, title: "Riemann and the primes")
        create(:speaker_talk_join, talk: talk)

        get assessment_assessment_path(talk.reload.assessment.id),
            params: { assessable_type: "Talk", assessable_id: talk.id },
            headers: { "Turbo-Frame" => "assessment-assessments-frame" }

        expect(response).to redirect_to(assessment_assessments_path(lecture_id: seminar.id))
        follow_redirect!
        expect(response.body).to include(talk.title)
      end

      it "renders the points tab when a non-submitter has been marked as participated" do
        tutorial = create(:tutorial, lecture: lecture)
        student = create(:confirmed_user)
        create(:tutorial_membership, tutorial: tutorial, user: student)
        assignment.assessment.tasks.create!(max_points: 10, position: 1)
        Assessment::Participation.create!(assessment: assignment.assessment,
                                          user: student, tutorial: tutorial)

        get assessment_assessment_path(assessment.id),
            params: { assessable_type: "Assignment", assessable_id: assignment.id,
                      tab: "points" },
            headers: { "Turbo-Frame" => "assessment-assessments-frame" }

        expect(response).to have_http_status(:success)
      end

      it "sends someone who opens the bare link to the lecture's assessment tab" do
        get assessment_assessment_path(assessment.id),
            params: { assessable_type: "Assignment", assessable_id: assignment.id,
                      tab: "tasks" }

        expect(response).to redirect_to(
          edit_lecture_path(lecture, tab: "assessments",
                                     assessment_id: assessment.id,
                                     assessable_type: "Assignment",
                                     assessable_id: assignment.id,
                                     assessment_tab: "tasks")
        )
      end
    end

    context "as a student" do
      before { sign_in student }

      it "redirects to root (unauthorized)" do
        get assessment_assessment_path(assessment.id),
            params: { assessable_type: "Assignment", assessable_id: assignment.id }
        expect(response).to redirect_to(root_path)
      end
    end

    context "when assessable does not exist" do
      before { sign_in teacher }

      it "redirects when assessable not found" do
        get assessment_assessment_path(assessment.id),
            params: { assessable_type: "Assignment", assessable_id: 99_999 }
        expect(response).to redirect_to(root_path)
      end
    end

    context "when assessable has no assessment" do
      let(:assignment_no_assessment) { create(:valid_assignment, lecture: lecture) }

      before do
        sign_in teacher
        assignment_no_assessment.assessment&.destroy
      end

      it "redirects with alert" do
        get assessment_assessment_path(assignment_no_assessment.id),
            params: { assessable_type: "Assignment", assessable_id: assignment_no_assessment.id }
        expect(response).to redirect_to(assessment_assessments_path(lecture_id: lecture.id))
      end
    end
  end

  describe "PATCH /assessment/assessments/:id" do
    let!(:assignment) { create(:valid_assignment, lecture: lecture, title: "Old Title") }
    let!(:assessment) { assignment.assessment }

    before { sign_in teacher }

    it "sends a talk's assessment to the seminar's table instead of a dashboard" do
      seminar = create(:lecture, :is_seminar, teacher: teacher)
      talk = create(:talk, lecture: seminar)

      patch assessment_assessment_path(talk.reload.assessment.id),
            params: { assessment_assessment: { requires_submission: false } },
            as: :turbo_stream

      expect(response).to redirect_to(edit_lecture_path(seminar, tab: "assessments"))
    end

    context "with valid parameters" do
      it "updates the assessment" do
        patch assessment_assessment_path(assessment.id),
              params: {
                assessment_assessment: {
                  assessable_attributes: {
                    id: assignment.id,
                    title: "New Title"
                  }
                }
              },
              as: :turbo_stream
        assignment.reload
        expect(assignment.title).to eq("New Title")
      end

      it "renders turbo_stream" do
        patch assessment_assessment_path(assessment.id),
              params: {
                assessment_assessment: {
                  assessable_attributes: {
                    id: assignment.id,
                    title: "New Title"
                  }
                }
              },
              as: :turbo_stream
        expect(response).to have_http_status(:success)
        expect(response.media_type).to eq(Mime[:turbo_stream])
        expect(response.body).to include("assessments_container")
      end

      it "sets a test's passing threshold, and takes it off again" do
        test = create(:valid_assignment, lecture: lecture, kind: :test,
                                         deadline: 1.week.from_now)
        threshold = lambda do |value|
          patch(assessment_assessment_path(test.assessment.id),
                params: { assessment_assessment: {
                  assessable_attributes: { id: test.id, passing_points: value }
                } },
                as: :turbo_stream)
          test.reload.passing_points
        end

        expect(threshold.call("5")).to eq(5)
        expect(threshold.call("")).to be_nil
      end

      it "sets the passing threshold of a test written weeks ago" do
        test = Timecop.travel(4.weeks.ago) do
          create(:valid_assignment, lecture: lecture, kind: :test, deadline: Time.zone.now)
        end

        patch assessment_assessment_path(test.assessment.id),
              params: { assessment_assessment: {
                assessable_attributes: { id: test.id, test_week: test.test_week.iso8601,
                                         test_week_count: "1", passing_points: "5" }
              } },
              as: :turbo_stream

        expect(test.reload.passing_points).to eq(5)
      end

      it "lists a test's passing threshold in the overview" do
        create(:valid_assignment, lecture: lecture, kind: :test, passing_points: 4.5)

        get assessment_assessments_path(lecture_id: lecture.id)

        expect(response.body).to include(I18n.t("assessment.test.passing_points"))
        cells = Nokogiri::HTML(response.body).css("#assessment-tests-list td")
        expect(cells.map { |cell| cell.text.squish })
          .to include("4.5 #{I18n.t("assessment.task.points_abbrev")}")
      end

      it "moves a test to the week it is given, due with its Sunday" do
        test = create(:valid_assignment, lecture: lecture, kind: :test,
                                         deadline: 1.week.from_now)
        monday = 3.weeks.from_now.to_date.beginning_of_week

        patch assessment_assessment_path(test.assessment.id),
              params: {
                assessment_assessment: {
                  assessable_attributes: { id: test.id, test_week: monday.iso8601 }
                }
              },
              as: :turbo_stream

        expect(test.reload.deadline).to be_within(1.second).of(monday.end_of_week.end_of_day)
      end

      it "makes a test longer without moving its first week" do
        test = create(:valid_assignment, lecture: lecture, kind: :test,
                                         deadline: 1.week.from_now)
        monday = test.test_week

        patch assessment_assessment_path(test.assessment.id),
              params: {
                assessment_assessment: {
                  assessable_attributes: { id: test.id, test_week: monday.iso8601,
                                           test_week_count: "3" }
                }
              },
              as: :turbo_stream

        expect(test.reload.test_period).to eq(monday..(monday + 20))
      end
    end

    context "with invalid parameters" do
      it "does not update the assessment" do
        patch assessment_assessment_path(assessment.id),
              params: {
                assessment_assessment: {
                  assessable_attributes: {
                    id: assignment.id,
                    title: ""
                  }
                }
              },
              as: :turbo_stream
        assignment.reload
        expect(assignment.title).to eq("Old Title")
      end

      it "renders unprocessable_content" do
        patch assessment_assessment_path(assessment.id),
              params: {
                assessment_assessment: {
                  assessable_attributes: {
                    id: assignment.id,
                    title: ""
                  }
                }
              },
              as: :turbo_stream
        expect(response).to have_http_status(:unprocessable_content)
        expect(response.media_type).to eq(Mime[:turbo_stream])
        expect(response.body).to include("assessments_container")
      end
    end
  end

  describe "PATCH /assessment/assessments/tests_in_points_total" do
    def test_points_path(**params)
      tests_in_points_total_assessment_assessments_path(lecture_id: lecture.id, **params)
    end

    context "as a teacher" do
      before { sign_in teacher }

      it "offers the choice below the tests it is about" do
        create(:valid_assignment, lecture: lecture, kind: :test)

        get assessment_assessments_path(lecture_id: lecture.id)

        expect(response.body).to include(
          CGI.escapeHTML(I18n.t("assessment.tests_in_points_total.label"))
        )
        expect(response.body).to include(
          CGI.escapeHTML(I18n.t("assessment.tests_in_points_total.exclude_dialog.body"))
        )
      end

      it "does not offer it while the lecture has no test" do
        create(:valid_assignment, lecture: lecture)

        get assessment_assessments_path(lecture_id: lecture.id)

        expect(response.body).not_to include(
          CGI.escapeHTML(I18n.t("assessment.tests_in_points_total.label"))
        )
      end

      it "asks the other question once the tests are out of the total" do
        create(:valid_assignment, lecture: lecture, kind: :test)
        lecture.update!(tests_in_points_total: false)

        get assessment_assessments_path(lecture_id: lecture.id)

        expect(response.body).to include(
          CGI.escapeHTML(I18n.t("assessment.tests_in_points_total.include_dialog.body"))
        )
      end

      it "says that decisions already taken stay" do
        create(:valid_assignment, lecture: lecture, kind: :test)
        create(:student_performance_certification, :passed, lecture: lecture)

        get assessment_assessments_path(lecture_id: lecture.id)

        expect(response.body).to include(
          CGI.escapeHTML(
            I18n.t("assessment.tests_in_points_total.decisions_stay",
                   count: 1, tab: I18n.t("assessment.tabs.certifications"))
          )
        )
      end

      it "takes the tests out of the points total" do
        patch test_points_path(counted: "0")

        expect(lecture.reload.tests_in_points_total?).to be(false)
        expect(response).to redirect_to(
          assessment_assessments_path(lecture_id: lecture.id, tab: "assessments")
        )
      end

      it "puts them back" do
        lecture.update!(tests_in_points_total: false)

        patch test_points_path(counted: "1")

        expect(lecture.reload.tests_in_points_total?).to be(true)
      end
    end

    it "is refused to a student" do
      sign_in student

      patch test_points_path(counted: "0")

      expect(lecture.reload.tests_in_points_total?).to be(true)
    end

    it "is open to an editor and refused to a tutor of the lecture" do
      tutor = create(:confirmed_user)
      create(:tutorial, lecture: lecture, tutors: [tutor])

      sign_in tutor
      patch test_points_path(counted: "0")
      expect(lecture.reload.tests_in_points_total?).to be(true)

      sign_in editor
      patch test_points_path(counted: "0")
      expect(lecture.reload.tests_in_points_total?).to be(false)
    end

    it "refuses a request that does not say which way" do
      sign_in teacher

      [{}, { counted: "unexpected" }, { counted: ["1"] }].each do |params|
        patch test_points_path(**params)

        expect(response).to have_http_status(:bad_request)
        expect(lecture.reload.tests_in_points_total?).to be(true)
      end
    end

    # 20 of 30 with the test, 12 of 20 without it: the rule's 65 % are met
    # only while the test counts.
    it "keeps a computed decision the new total contradicts, and has it flagged" do
      sign_in teacher
      create(:lecture_membership, lecture: lecture, user: student)
      { homework: [20, 12], test: [10, 8] }.each do |kind, (max, points)|
        assignment = create(:assignment, :expired, lecture: lecture, kind: kind)
        task = create(:assessment_task, assessment: assignment.assessment, max_points: max)
        row = create(:assessment_participation, :reviewed, assessment: assignment.assessment,
                                                           user: student)
        create(:assessment_task_point, task: task, assessment_participation: row,
                                       points: points)
      end
      lecture.update!(assignments_complete: true)
      rule = create(:student_performance_rule, :active, :with_percentage,
                    lecture: lecture, min_percentage: 65)
      decision = create(:student_performance_certification, :passed, lecture: lecture,
                                                                     user: student, rule: rule)

      patch test_points_path(counted: "0")

      expect(decision.reload).to be_passed
      get lecture_student_performance_certifications_path(lecture)
      expect(response.body).to include(
        I18n.t("student_performance.certifications.index.disagreeing_warning", count: 1)
      )
    end
  end

  describe "PATCH /assessment/assessments/assignments_complete" do
    context "as a teacher" do
      before { sign_in teacher }

      it "offers the statement next to the list it is about" do
        create(:valid_assignment, lecture: lecture)

        get assessment_assessments_path(lecture_id: lecture.id)

        expect(response.body).to include(
          CGI.escapeHTML(I18n.t("assessment.assignments_complete.label"))
        )
      end

      # Both directions turn every eligibility verdict over, so the page asks
      # first - and the question it asks depends on which way the tick is
      # about to go.
      it "asks before closing the list, and says what closing does" do
        create(:valid_assignment, lecture: lecture)

        get assessment_assessments_path(lecture_id: lecture.id)

        expect(response.body).to include(
          CGI.escapeHTML(
            I18n.t("assessment.assignments_complete.close_dialog.body")
          )
        )
      end

      it "asks before reopening a list nobody has decided anything on" do
        create(:valid_assignment, lecture: lecture)
        lecture.update!(assignments_complete: true)

        get assessment_assessments_path(lecture_id: lecture.id)

        expect(response.body).to include(
          CGI.escapeHTML(
            I18n.t("assessment.assignments_complete.open_dialog.body")
          )
        )
        expect(response.body).not_to include(
          I18n.t("assessment.assignments_complete.reopen_dialog.reset")
        )
      end

      it "closes the list" do
        patch assignments_complete_assessment_assessments_path(
          lecture_id: lecture.id, complete: "1"
        )

        expect(lecture.reload.assignments_complete?).to be(true)
        expect(response).to redirect_to(
          assessment_assessments_path(lecture_id: lecture.id,
                                      tab: "assessments")
        )
      end

      it "takes the statement back" do
        lecture.update!(assignments_complete: true)

        patch assignments_complete_assessment_assessments_path(
          lecture_id: lecture.id, complete: "0"
        )

        expect(lecture.reload.assignments_complete?).to be(false)
      end

      context "with decisions on record" do
        let!(:computed) do
          create(:student_performance_certification, :passed, lecture: lecture)
        end

        let!(:manual) do
          create(:student_performance_certification, :failed, :manual,
                 lecture: lecture)
        end

        let!(:rule) do
          create(:student_performance_rule, :active, :with_percentage, lecture: lecture)
        end

        before { lecture.update!(assignments_complete: true) }

        it "asks before reopening the list, counting nobody who has left" do
          former = create(:confirmed_user)
          create(:lecture_membership, lecture: lecture, user: former).exclude!(by: former)
          create(:student_performance_certification, :passed, lecture: lecture, user: former)
          # Creating an assignment clears `assignments_complete`, so it is
          # set again here.
          create(:valid_assignment, lecture: lecture)
          lecture.update!(assignments_complete: true)

          get assessment_assessments_path(lecture_id: lecture.id)

          expect(response.body).to include(
            CGI.escapeHTML(
              I18n.t("assessment.assignments_complete.reopen_dialog.body",
                     count: 1)
            )
          )
        end

        it "offers no reset while a running registration asks for the decisions" do
          create(:valid_assignment, lecture: lecture)
          lecture.update!(assignments_complete: true, uses_exam_eligibility: true)
          policy = create(:registration_policy, :student_performance,
                          config: { "lecture_ids" => [lecture.id.to_s] })

          get assessment_assessments_path(lecture_id: lecture.id)

          expect(response.body).to include(
            CGI.escapeHTML(
              I18n.t("assessment.assignments_complete.reopen_dialog.body_in_use",
                     count: 1, campaigns: policy.registration_campaign.campaignable.title)
            )
          )
          expect(response.body).not_to include(
            I18n.t("assessment.assignments_complete.reopen_dialog.reset")
          )
        end

        it "offers no reset for a rule the open list does not hold back" do
          rule.update!(threshold_mode: :none, min_percentage: nil)
          create(:valid_assignment, lecture: lecture)
          lecture.update!(assignments_complete: true)

          get assessment_assessments_path(lecture_id: lecture.id)

          expect(response.body).to include(
            CGI.escapeHTML(
              I18n.t("assessment.assignments_complete.open_dialog.body")
            )
          )
          expect(response.body).not_to include(
            I18n.t("assessment.assignments_complete.reopen_dialog.reset")
          )
        end

        # The list is open, so the question is the other one: what closing it
        # would do. Nothing is said about decisions, because closing leaves
        # them alone.
        it "asks about closing instead while the list is still open" do
          lecture.update!(assignments_complete: false)
          create(:valid_assignment, lecture: lecture)

          get assessment_assessments_path(lecture_id: lecture.id)

          expect(response.body).to include(
            CGI.escapeHTML(
              I18n.t("assessment.assignments_complete.close_dialog.body")
            )
          )
          expect(response.body).not_to include(
            I18n.t("assessment.assignments_complete.reopen_dialog.reset")
          )
        end

        it "keeps the decisions unless told otherwise" do
          patch assignments_complete_assessment_assessments_path(
            lecture_id: lecture.id, complete: "0"
          )

          expect(lecture.reload.assignments_complete?).to be(false)
          expect(StudentPerformance::Certification.exists?(computed.id)).to be(true)
        end

        it "keeps the decisions while a running registration asks for them" do
          lecture.update!(uses_exam_eligibility: true)
          policy = FactoryBot.create(:registration_policy, :student_performance,
                                     config: { "lecture_ids" => [lecture.id.to_s] })

          patch assignments_complete_assessment_assessments_path(
            lecture_id: lecture.id, complete: "0", reset_certifications: "1"
          )

          expect(lecture.reload.assignments_complete?).to be(false)
          expect(StudentPerformance::Certification.exists?(computed.id)).to be(true)
          expect(flash[:notice]).to be_nil
          expect(flash[:alert]).to include(policy.registration_campaign.campaignable.title)
        end

        it "drops the computed decisions when told to, and keeps the manual ones" do
          patch assignments_complete_assessment_assessments_path(
            lecture_id: lecture.id, complete: "0", reset_certifications: "1"
          )

          expect(lecture.reload.assignments_complete?).to be(false)
          expect(StudentPerformance::Certification.exists?(computed.id)).to be(false)
          expect(StudentPerformance::Certification.exists?(manual.id)).to be(true)
        end

        # Such a rule proposes the same with the list open, so no computed
        # decision contradicts it and the dialog offers no reset.
        it "does not drop anything for a rule without a points threshold" do
          rule.update!(threshold_mode: :none, min_percentage: nil)

          patch assignments_complete_assessment_assessments_path(
            lecture_id: lecture.id, complete: "0", reset_certifications: "1"
          )

          expect(lecture.reload.assignments_complete?).to be(false)
          expect(StudentPerformance::Certification.exists?(computed.id)).to be(true)
        end

        # The dialog is shown while the list is closed. Sending its answer a
        # second time must not undo a "keep" from the first one.
        it "does not drop anything when the list is open already" do
          lecture.update!(assignments_complete: false)

          patch assignments_complete_assessment_assessments_path(
            lecture_id: lecture.id, complete: "0", reset_certifications: "1"
          )

          expect(StudentPerformance::Certification.exists?(computed.id)).to be(true)
        end

        it "does not drop anything when closing the list" do
          lecture.update!(assignments_complete: false)

          patch assignments_complete_assessment_assessments_path(
            lecture_id: lecture.id, complete: "1", reset_certifications: "1"
          )

          expect(StudentPerformance::Certification.exists?(computed.id)).to be(true)
        end
      end
    end

    context "as a student" do
      before { sign_in student }

      it "redirects to root (unauthorized)" do
        patch assignments_complete_assessment_assessments_path(
          lecture_id: lecture.id, complete: "1"
        )

        expect(response).to redirect_to(root_path)
        expect(lecture.reload.assignments_complete?).to be(false)
      end
    end
  end

  describe "locale handling" do
    let(:german_lecture) { create(:lecture, teacher: teacher, locale: "de") }

    context "as a teacher" do
      before { sign_in teacher }

      around { |example| I18n.with_locale(I18n.locale) { example.run } }

      it "answers a German lecture in the teacher's English for index" do
        get assessment_assessments_path(lecture_id: german_lecture.id)
        expect(response.body).to include(I18n.t("buttons.cancel", locale: :en))
        expect(response.body).not_to include(I18n.t("buttons.cancel", locale: :de))
      end
    end
  end

  describe "authorization" do
    context "when user is not signed in" do
      it "redirects index to sign in page" do
        get assessment_assessments_path(lecture_id: lecture.id)
        expect(response).to have_http_status(:redirect)
      end

      it "redirects show to sign in page" do
        assignment = create(:valid_assignment, lecture: lecture)
        assessment = assignment.assessment
        get assessment_assessment_path(assessment.id),
            params: { assessable_type: "Assignment", assessable_id: assignment.id }
        expect(response).to have_http_status(:redirect)
      end
    end

    context "when user cannot edit lecture" do
      let(:other_user) { create(:confirmed_user) }

      before { sign_in other_user }

      it "redirects index to root" do
        get assessment_assessments_path(lecture_id: lecture.id)
        expect(response).to redirect_to(root_path)
      end

      it "redirects show to root" do
        assignment = create(:valid_assignment, lecture: lecture)
        assessment = assignment.assessment
        get assessment_assessment_path(assessment.id),
            params: { assessable_type: "Assignment", assessable_id: assignment.id }
        expect(response).to redirect_to(root_path)
      end
    end
  end

  describe "data loading" do
    before { sign_in teacher }

    context "for index action" do
      it "loads assignments for regular lectures" do
        create(:valid_assignment, lecture: lecture, title: "Assignment 1")
        create(:valid_assignment, lecture: lecture, title: "Assignment 2")

        get assessment_assessments_path(lecture_id: lecture.id)

        expect(response.body).to include("Assignment 1")
        expect(response.body).to include("Assignment 2")
      end

      it "orders assignments by created_at desc" do
        create(:valid_assignment, lecture: lecture, title: "First",
                                  created_at: 2.days.ago)
        create(:valid_assignment, lecture: lecture, title: "Second",
                                  created_at: 1.day.ago)
        create(:valid_assignment, lecture: lecture, title: "Third",
                                  created_at: Time.zone.now)

        get assessment_assessments_path(lecture_id: lecture.id)

        body = response.body
        # Match the link text, since bare words like "First" also occur in
        # unrelated markup (e.g. the `focusFirstUser` action in the navbar).
        third_pos = body.index(">Third</a>")
        second_pos = body.index(">Second</a>")
        first_pos = body.index(">First</a>")

        expect(third_pos).to be < second_pos
        expect(second_pos).to be < first_pos
      end

      it "separates assessables with and without assessments" do
        create(:valid_assignment, lecture: lecture, title: "With Assessment")
        assignment_without = create(:valid_assignment, lecture: lecture,
                                                       title: "Without Assessment")
        assignment_without.assessment&.destroy

        get assessment_assessments_path(lecture_id: lecture.id)

        expect(response.body).to include("With Assessment")
        expect(response.body).to include("Without Assessment")
      end
    end
  end

  describe "edge cases" do
    before { sign_in teacher }

    context "when lecture has no assignments" do
      it "renders empty state" do
        get assessment_assessments_path(lecture_id: lecture.id)
        expect(response).to have_http_status(:success)
      end
    end
  end
end
