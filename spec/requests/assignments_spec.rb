require "rails_helper"

RSpec.describe("Assignments", type: :request) do
  let(:teacher) { create(:confirmed_user) }
  let(:editor) { create(:confirmed_user) }
  let(:student) { create(:confirmed_user) }
  let(:lecture) { create(:lecture, :released_for_all, teacher: teacher) }
  let!(:assignment) { create(:valid_assignment, lecture: lecture) }

  before do
    create(:editable_user_join, user: editor, editable: lecture)
  end
  describe "GET /assignments/new" do
    context "as a teacher" do
      before { sign_in teacher }

      it "returns http success with turbo_stream" do
        get new_assignment_path(lecture_id: lecture.id), as: :turbo_stream
        expect(response).to have_http_status(:success)
        expect(response.media_type).to eq(Mime[:turbo_stream])
      end

      it "renders the form" do
        get new_assignment_path(lecture_id: lecture.id), as: :turbo_stream
        expect(response.body).to include("assessments_container")
        expect(response.body).to include("Add assignment")
      end

      it "shows what a title looks like, for a sheet and for a test" do
        get new_assignment_path(lecture_id: lecture.id), as: :turbo_stream
        expect(response.body).to include(I18n.t("admin.assignment.title_placeholder"))

        get new_assignment_path(lecture_id: lecture.id, kind: "test"), as: :turbo_stream
        expect(response.body).to include(I18n.t("assessment.test.title_placeholder"))
      end
    end

    context "as an editor" do
      before { sign_in editor }

      it "returns http success" do
        get new_assignment_path(lecture_id: lecture.id), as: :turbo_stream
        expect(response).to have_http_status(:success)
      end
    end

    context "as a student" do
      before { sign_in student }

      it "redirects unauthorized users" do
        get new_assignment_path(lecture_id: lecture.id), as: :turbo_stream
        expect(response).to have_http_status(:redirect)
      end
    end
  end

  describe "GET /assignments/:id/edit" do
    context "as a teacher" do
      before { sign_in teacher }

      it "returns http success" do
        get edit_assignment_path(assignment), xhr: true
        expect(response).to have_http_status(:success)
      end

      # Escaped, because the factory's title comes from Faker and every so
      # often carries an apostrophe - which the response spells `&#39;`.
      it "renders the form with assignment data" do
        get edit_assignment_path(assignment), xhr: true
        expect(response.body).to include(CGI.escapeHTML(assignment.title))
      end
    end

    context "as an editor" do
      before { sign_in editor }

      it "returns http success" do
        get edit_assignment_path(assignment), xhr: true
        expect(response).to have_http_status(:success)
      end
    end

    context "as a student" do
      before { sign_in student }

      it "redirects unauthorized users" do
        get edit_assignment_path(assignment), xhr: true
        expect(response).to have_http_status(:redirect)
      end
    end
  end

  describe "POST /assignments" do
    let(:valid_attributes) do
      {
        title: "New Assignment",
        lecture_id: lecture.id,
        deadline: 2.weeks.from_now.iso8601,
        accepted_file_type: ".pdf"
      }
    end

    let(:invalid_attributes) do
      {
        title: "",
        lecture_id: lecture.id,
        deadline: 1.day.ago.iso8601
      }
    end

    context "as a teacher" do
      before { sign_in teacher }

      # The kind is the form's to set once; what comes with it - the week,
      # no hand-in - is the model's, and the response leads to the problems.
      context "with a test" do
        # The lecture's term may lie ahead; the weeks on offer are its.
        let(:first_week) do
          [lecture.begin_date, Time.zone.today.prev_week].max.beginning_of_week
        end
        let(:monday) { first_week + 14 }
        let(:test_attributes) do
          valid_attributes.except(:deadline)
                          .merge(title: "Test 1", kind: "test", test_week: monday.iso8601)
        end

        it "offers the form for one, with the term's weeks and without a hand-in setting" do
          get new_assignment_path(lecture_id: lecture.id, kind: "test"), as: :turbo_stream

          expect(response.body).to include("Add test")
          weeks = Nokogiri::HTML(response.body).css("select[name='assignment[test_week]'] option")
          expect(weeks.pluck("value")).to include(monday.iso8601)
          expect(weeks.first["value"]).to eq(first_week.iso8601)
          counts = Nokogiri::HTML(response.body)
                           .css("select[name='assignment[test_week_count]'] option")
          expect(counts.map(&:text)).to eq(["1 week", "2 weeks", "3 weeks", "4 weeks",
                                            "5 weeks", "6 weeks"])
          expect(counts.select { |count| count["selected"] }.map(&:text)).to eq(["1 week"])
          expect(response.body).not_to include("Digital submission via MaMpf")
        end

        it "creates one lasting several weeks, due with the end of the last" do
          post(assignments_path,
               params: { assignment: test_attributes.merge(test_week_count: "2") },
               as: :turbo_stream)

          test = Assignment.find_by!(title: "Test 1")
          expect(test.test_week).to eq(monday)
          expect(test.deadline).to be_within(1.second).of((monday + 13).end_of_day)
        end

        # Without a term, last week opens the list, and the form must not take
        # it for the default.
        it "picks this week for a new one" do
          loose = create(:lecture, :term_independent, teacher: teacher)
          get new_assignment_path(lecture_id: loose.id, kind: "test"), as: :turbo_stream

          weeks = Nokogiri::HTML(response.body).css("select[name='assignment[test_week]'] option")
          expect(weeks.first["value"]).to eq(Time.zone.today.prev_week.iso8601)
          expect(weeks.select { |week| week["selected"] }.pluck("value"))
            .to eq([Time.zone.today.beginning_of_week.iso8601])
        end

        it "picks the term's first week for a new one while the term lies ahead" do
          ahead = Term.find_by(year: Time.zone.today.year + 1, season: "SS") ||
                  create(:term, year: Time.zone.today.year + 1, season: "SS")
          later = create(:lecture, term: ahead, teacher: teacher)
          get new_assignment_path(lecture_id: later.id, kind: "test"), as: :turbo_stream

          weeks = Nokogiri::HTML(response.body).css("select[name='assignment[test_week]'] option")
          expect(weeks.select { |week| week["selected"] }.pluck("value"))
            .to eq([ahead.begin_date.beginning_of_week.iso8601])
        end

        it "creates one for last week, written before it was set up" do
          last_monday = Time.zone.today.prev_week

          expect do
            post(assignments_path,
                 params: { assignment: test_attributes.merge(test_week: last_monday.iso8601) },
                 as: :turbo_stream)
          end.to change(Assignment, :count).by(1)

          test = Assignment.find_by!(title: "Test 1")
          expect(test.deadline).to be_within(1.second).of(last_monday.end_of_week.end_of_day)
        end

        it "refuses one for the week before last" do
          monday = Time.zone.today.prev_week - 7

          expect do
            post(assignments_path,
                 params: { assignment: test_attributes.merge(test_week: monday.iso8601) },
                 as: :turbo_stream)
          end.not_to change(Assignment, :count)
          expect(response).to have_http_status(:unprocessable_content)
          week = Nokogiri::HTML(response.body).at_css("select[name='assignment[test_week]']")
          expect(week["class"]).to include("is-invalid")
          expect(week.next_element.text)
            .to eq("The test week can't be earlier than last week.")
        end

        it "creates it due with its week, taking no hand-in" do
          expect do
            post(assignments_path, params: { assignment: test_attributes }, as: :turbo_stream)
          end.to change(Assignment, :count).by(1)

          test = Assignment.find_by!(title: "Test 1")
          expect(test).to be_kind_test
          expect(test.deadline).to be_within(1.second).of(monday.end_of_week.end_of_day)
          expect(test.assessment.requires_submission).to be(false)
          expect(response).to have_http_status(:ok)
        end

        it "creates it with the passing threshold it is given" do
          post(assignments_path,
               params: { assignment: test_attributes.merge(passing_points: "4.5") },
               as: :turbo_stream)

          expect(Assignment.find_by!(title: "Test 1").passing_points).to eq(4.5)
        end

        it "takes a kind it does not know for homework" do
          get new_assignment_path(lecture_id: lecture.id, kind: "quiz"), as: :turbo_stream

          expect(response).to have_http_status(:ok)
          expect(response.body).to include("Digital submission via MaMpf")
        end
      end

      context "with valid parameters" do
        it "creates a new assignment" do
          expect do
            post(assignments_path,
                 params: { assignment: valid_attributes },
                 as: :turbo_stream)
          end.to change(Assignment, :count).by(1)
        end

        it "creates an associated assessment" do
          expect do
            post(assignments_path,
                 params: { assignment: valid_attributes },
                 as: :turbo_stream)
          end.to change(Assessment::Assessment, :count).by(1)
        end

        it "renders a successful turbo_stream response" do
          post assignments_path,
               params: { assignment: valid_attributes },
               as: :turbo_stream
          expect(response).to have_http_status(:ok)
          expect(response.media_type).to eq(Mime[:turbo_stream])
        end

        it "clears the form container" do
          post assignments_path,
               params: { assignment: valid_attributes },
               as: :turbo_stream
          expect(response.body).to include("assessments_container")
        end

        it "prepends the new assignment to the list" do
          post assignments_path,
               params: { assignment: valid_attributes },
               as: :turbo_stream
          expect(response.body).to include("id=\"dashboard-assignment-")
        end
      end

      context "with invalid parameters" do
        it "does not create a new assignment" do
          expect do
            post(assignments_path,
                 params: { assignment: invalid_attributes },
                 as: :turbo_stream)
          end.not_to change(Assignment, :count)
        end

        it "renders an unprocessable_content response" do
          post assignments_path,
               params: { assignment: invalid_attributes },
               as: :turbo_stream
          expect(response).to have_http_status(:unprocessable_content)
        end

        it "keeps the digital-submission box as posted when the save is refused" do
          { "1" => "checked", "0" => nil }.each do |posted, expected|
            post assignments_path,
                 params: { assignment: valid_attributes.merge(deadline: 1.day.ago.iso8601,
                                                              requires_submission: posted) },
                 as: :turbo_stream

            box = Nokogiri::HTML(response.body)
                          .at_css("input[type=checkbox][name='assignment[requires_submission]']")
            expect(box["checked"]).to eq(expected)
          end
        end

        it "creates no hand-in when the box was unticked" do
          post assignments_path,
               params: { assignment: valid_attributes.merge(requires_submission: "0") },
               as: :turbo_stream

          expect(Assignment.last.assessment.requires_submission).to be(false)
        end

        it "renders the form with errors" do
          post assignments_path,
               params: { assignment: invalid_attributes },
               as: :turbo_stream
          expect(response.body).to include("assessments_container")
          expect(response.body).to include("is-invalid")
        end
      end
    end

    context "as an editor" do
      before { sign_in editor }

      it "creates a new assignment" do
        expect do
          post(assignments_path,
               params: { assignment: valid_attributes },
               as: :turbo_stream)
        end.to change(Assignment, :count).by(1)
      end
    end

    context "as a student" do
      before { sign_in student }

      it "redirects unauthorized users" do
        post assignments_path,
             params: { assignment: valid_attributes },
             as: :turbo_stream
        expect(response).to have_http_status(:redirect)
      end
    end
  end

  describe "PATCH /assignments/:id" do
    let(:valid_attributes) do
      {
        title: "Updated Assignment Title",
        deadline: 3.weeks.from_now.iso8601,
        accepted_file_type: ".zip"
      }
    end

    let(:invalid_attributes) do
      {
        title: "",
        deadline: 1.day.ago.iso8601
      }
    end

    context "as a teacher" do
      before { sign_in teacher }

      context "with valid parameters" do
        it "updates the assignment" do
          patch assignment_path(assignment),
                params: { assignment: valid_attributes },
                xhr: true
          assignment.reload
          expect(assignment.title).to eq("Updated Assignment Title")
          expect(assignment.accepted_file_type).to eq(".zip")
        end

        it "renders a successful response" do
          patch assignment_path(assignment),
                params: { assignment: valid_attributes },
                xhr: true
          expect(response).to have_http_status(:ok)
        end

        it "renders the updated assignment row" do
          patch assignment_path(assignment),
                params: { assignment: valid_attributes },
                xhr: true
          expect(response.body).to include("Updated Assignment Title")
        end

        context "when clearing medium_id" do
          let(:medium) do
            create(:medium, :with_description, :with_editors, teachable: lecture, released: "all",
                                                              sort: "Script")
          end

          before do
            assignment.update!(medium: medium)
          end

          it "removes the medium association" do
            patch assignment_path(assignment),
                  params: { assignment: valid_attributes.merge(medium_id: "") },
                  xhr: true
            assignment.reload
            expect(assignment.medium).to be_nil
          end
        end
      end

      context "with invalid parameters" do
        it "does not update the assignment" do
          original_title = assignment.title
          patch assignment_path(assignment),
                params: { assignment: invalid_attributes },
                xhr: true
          assignment.reload
          expect(assignment.title).to eq(original_title)
        end

        it "renders a successful response" do
          patch assignment_path(assignment),
                params: { assignment: invalid_attributes },
                xhr: true
          expect(response).to have_http_status(:ok)
        end
      end
    end

    context "as an editor" do
      before { sign_in editor }

      it "updates the assignment" do
        patch assignment_path(assignment),
              params: { assignment: valid_attributes },
              xhr: true
        assignment.reload
        expect(assignment.title).to eq("Updated Assignment Title")
      end
    end

    context "as a student" do
      before { sign_in student }

      it "does not update the assignment" do
        original_title = assignment.title
        patch assignment_path(assignment),
              params: { assignment: valid_attributes },
              xhr: true
        assignment.reload
        expect(assignment.title).to eq(original_title)
      end
    end
  end

  describe "DELETE /assignments/:id" do
    context "as a teacher" do
      before { sign_in teacher }

      it "destroys the assignment" do
        expect do
          delete(assignment_path(assignment), as: :turbo_stream)
        end.to change(Assignment, :count).by(-1)
      end

      it "destroys the associated assessment" do
        fresh_assignment = create(:valid_assignment, lecture: lecture)
        assessment_id = fresh_assignment.reload.assessment.id

        delete assignment_path(fresh_assignment), as: :turbo_stream
        expect { Assessment::Assessment.find(assessment_id) }.to raise_error(ActiveRecord::RecordNotFound)
      end

      it "destroys associated participations" do
        fresh_assignment = create(:valid_assignment, lecture: lecture)
        assessment = fresh_assignment.reload.assessment
        student_user = create(:confirmed_user)
        create(:assessment_participation, assessment: assessment, user: student_user)

        expect do
          delete(assignment_path(fresh_assignment), as: :turbo_stream)
        end.to change(Assessment::Participation, :count).by(-1)
      end

      it "renders a successful turbo_stream response" do
        delete assignment_path(assignment), as: :turbo_stream
        expect(response).to have_http_status(:ok)
        expect(response.media_type).to eq(Mime[:turbo_stream])
      end

      it "answers with the tab, the sheet gone from it" do
        delete assignment_path(assignment), as: :turbo_stream
        expect(response.body).to include(I18n.t("admin.assignment.new"))
        expect(response.body).not_to include(ActionView::RecordIdentifier.dom_id(assignment))
      end

      # The tab comes back whole, so a sheet still to appear with a medium's
      # release stays on it when the last existing sheet goes.
      it "keeps a scheduled sheet on the tab after the last sheet is deleted" do
        medium = create(:lecture_medium, :with_lecture_by_id, lecture_id: lecture.id,
                                                              sort: "Exercise")
        medium.update!(publisher: MediumPublisher.new(medium_id: medium.id, user_id: teacher.id,
                                                      release_now: false,
                                                      release_date: 2.days.from_now,
                                                      create_assignment: true,
                                                      assignment_title: "Sheet 9",
                                                      assignment_deadline: 9.days.from_now,
                                                      assignment_file_type: ".pdf"))

        delete assignment_path(assignment), as: :turbo_stream

        expect(response.body).to include("Sheet 9")
        expect(response.body).to include(I18n.t("admin.assignment.new"))
        expect(response.body).not_to include(I18n.t("assessment.no_assignments_yet"))
      end
    end

    context "as an editor" do
      before { sign_in editor }

      it "destroys the assignment" do
        expect do
          delete(assignment_path(assignment), as: :turbo_stream)
        end.to change(Assignment, :count).by(-1)
      end
    end

    context "as a student" do
      before { sign_in student }

      it "redirects unauthorized users" do
        delete assignment_path(assignment), as: :turbo_stream
        expect(response).to have_http_status(:redirect)
      end

      it "does not destroy the assignment" do
        expect do
          delete(assignment_path(assignment), as: :turbo_stream)
        end.not_to change(Assignment, :count)
      end
    end
  end

  describe "GET /assignments/cancel_edit" do
    context "as a teacher" do
      before { sign_in teacher }

      it "returns http success" do
        get cancel_edit_assignment_path(assignment), xhr: true
        expect(response).to have_http_status(:success)
      end
    end

    context "as an editor" do
      before { sign_in editor }

      it "returns http success" do
        get cancel_edit_assignment_path(assignment), xhr: true
        expect(response).to have_http_status(:success)
      end
    end
  end

  describe "GET /assignments/cancel_new" do
    context "as a teacher" do
      before { sign_in teacher }

      it "returns http success" do
        get cancel_new_assignment_path(lecture: lecture.id), xhr: true
        expect(response).to have_http_status(:success)
      end
    end

    context "as an editor" do
      before { sign_in editor }

      it "returns http success" do
        get cancel_new_assignment_path(lecture: lecture.id), xhr: true
        expect(response).to have_http_status(:success)
      end
    end

    context "as a student" do
      before { sign_in student }

      it "redirects unauthorized users" do
        get cancel_new_assignment_path(lecture: lecture.id), xhr: true
        expect(response).to have_http_status(:redirect)
      end
    end
  end

  describe "when assignment does not exist" do
    context "as a teacher" do
      before { sign_in teacher }

      it "redirects to root for edit" do
        get edit_assignment_path(id: 99_999), xhr: true
        expect(response).to redirect_to(root_path)
      end

      it "redirects to root for update" do
        patch assignment_path(id: 99_999),
              params: { assignment: { title: "Test" } },
              as: :turbo_stream
        expect(response).to redirect_to(root_path)
      end

      it "redirects to root for destroy" do
        delete assignment_path(id: 99_999), as: :turbo_stream
        expect(response).to redirect_to(root_path)
      end
    end
  end

  describe "locale handling" do
    let(:german_lecture) do
      create(:lecture, :released_for_all, teacher: teacher,
                                          locale: "de", course: create(:course, locale: "de"))
    end
    let(:german_assignment) { create(:valid_assignment, lecture: german_lecture) }

    context "as a teacher" do
      before { sign_in teacher }

      around { |example| I18n.with_locale(I18n.locale) { example.run } }

      it "answers a German lecture in the teacher's English for new" do
        get new_assignment_path(lecture_id: german_lecture.id), as: :turbo_stream
        expect(response.body).to include(I18n.t("buttons.cancel", locale: :en))
        expect(response.body).not_to include(I18n.t("buttons.cancel", locale: :de))
      end

      it "answers a German lecture in the teacher's English for edit" do
        get edit_assignment_path(german_assignment), xhr: true
        expect(response.body).to include(I18n.t("datetimepicker.invalid_date", locale: :en))
        expect(response.body).not_to include(I18n.t("datetimepicker.invalid_date", locale: :de))
      end

      it "answers a German lecture in the teacher's English for create" do
        post assignments_path,
             params: {
               assignment: {
                 title: "Test",
                 lecture_id: german_lecture.id,
                 deadline: 2.weeks.from_now.iso8601,
                 accepted_file_type: ".pdf"
               }
             },
             as: :turbo_stream
        expect(response.body).to include(I18n.t("buttons.cancel", locale: :en))
        expect(response.body).not_to include(I18n.t("buttons.cancel", locale: :de))
      end

      it "answers a German lecture in the teacher's English for update" do
        patch assignment_path(german_assignment),
              params: { assignment: { title: "Updated" } },
              xhr: true
        expect(response.body).to include(I18n.t("buttons.edit", locale: :en))
        expect(response.body).not_to include(I18n.t("buttons.edit", locale: :de))
      end
    end
  end
end
