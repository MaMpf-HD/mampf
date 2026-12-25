require "rails_helper"

RSpec.describe(ParticipationRowComponent, type: :component) do
  let(:teacher) { create(:confirmed_user) }
  let(:admin) { create(:confirmed_user, admin: true) }
  let(:tutor) { create(:confirmed_user) }
  let(:student) { create(:confirmed_user) }

  # set up for assignment
  let(:lecture) { create(:lecture, teacher: teacher, submission_grace_period: 70) }
  let(:tutorial) { create(:tutorial, :with_tutor_by_id, tutor_id: tutor.id, lecture: lecture) }
  let!(:assignment) do
    create(:assignment, :with_lecture, lecture: lecture, deadline: 1.hour.from_now)
  end
  let!(:assessment) do
    create(:assessment, requires_points: true, assessable: assignment, lecture: lecture)
  end
  let(:participation) do
    create(:assessment_participation, :submitted,
           assessment: assessment, user: student, tutorial: tutorial)
  end

  let(:component_tutor) do
    described_class.new(participation: participation, assessment: assessment,
                        grading_scope: tutorial)
  end
  let(:component_teacher) do
    described_class.new(participation: participation, assessment: assessment,
                        grading_scope: lecture)
  end

  # set up for talk
  let!(:seminar) { create(:seminar, teacher: teacher) }
  let!(:talk) do
    create(:talk, lecture: seminar, dates: [Date.new(2026, 5, 20), Date.new(2026, 5, 6)])
  end
  let!(:assessment_talk) do
    create(:assessment, requires_points: false, assessable: talk, lecture: seminar)
  end
  let(:participation_talk) do
    create(:assessment_participation, assessment: assessment_talk, user: student,
                                      grade_numeric: 1.3,
                                      graded_at: Time.zone.local(2024, 1, 1, 12, 0, 0),
                                      grader: tutor)
  end
  let(:component_tutor_talk) do
    described_class.new(participation: participation_talk, assessment: assessment_talk,
                        grading_scope: seminar)
  end
  let(:component_teacher_talk) do
    described_class.new(participation: participation_talk, assessment: assessment_talk,
                        grading_scope: seminar)
  end

  before do
    assignment.reload
    assessment.reload
  end

  describe "#initialize" do
    before do
      allow(vc_test_controller).to receive(:current_user).and_return(tutor)
    end

    context "when participation has no user" do
      let(:orphan_participation) do
        create(:assessment_participation, assessment: assessment, user: student, tutorial: tutorial)
          .tap { |p| allow(p).to receive(:user).and_return(nil) }
      end

      it "raises MissingUserError" do
        expect do
          described_class.new(participation: orphan_participation, assessment: assessment,
                              grading_scope: tutorial)
        end.to raise_error(ParticipationRowComponent::MissingUserError)
      end
    end

    context "when grading_scope is a Tutorial" do
      it "sets @tutorial" do
        expect(component_tutor.instance_variable_get(:@tutorial)).to eq(tutorial)
      end
    end

    context "when grading_scope is a Lecture" do
      it "leaves @tutorial nil" do
        expect(component_teacher.instance_variable_get(:@tutorial)).to be_nil
      end
    end
  end

  describe "#row_id" do
    it "returns the correct row id" do
      expect(component_tutor.row_id).to eq("points-participation-row-#{participation.id}")
    end
  end

  describe "#allow_grading?" do
    before do
      allow(vc_test_controller).to receive(:current_user).and_return(tutor)
    end

    context "when the assessable's grading is open" do
      before { Timecop.travel(3.hours.from_now) }
      after { Timecop.return }

      it "returns true" do
        expect(component_tutor.allow_grading?).to eq(true)
      end
    end

    context "when the assessable's grading is closed" do
      it "returns false" do
        expect(component_tutor.allow_grading?).to eq(false)
      end
    end
  end

  describe "the body" do
    it "is the sheet's tasks for an assignment" do
      expect(component_tutor.tasks?).to be(true)
      expect(component_tutor.single_grade?).to be(false)
    end

    it "is a single grade for a talk" do
      expect(component_tutor_talk.single_grade?).to be(true)
      expect(component_tutor_talk.tasks?).to be(false)
    end
  end

  describe "#tasks" do
    let!(:task) { create(:assessment_task, assessment: assessment) }

    it "returns persisted tasks from the assessable's assessment" do
      expect(component_tutor.tasks).to eq(assignment.reload.assessment.persisted_tasks)
    end
  end

  describe "#extract_task_points_participation" do
    let!(:task) { create(:assessment_task, assessment: assessment) }

    # Points may only be written once the deadline has passed.
    before do
      participation
      Timecop.travel(3.hours.from_now)
    end

    after { Timecop.return }

    context "when task points exist" do
      it "returns the points" do
        create(:assessment_task_point, assessment_participation: participation, task: task,
                                       points: 8.0)
        expect(component_tutor.extract_task_points_participation(task)).to eq(8.0)
      end
    end

    context "when no task points exist" do
      it "returns nil" do
        create(:assessment_task_point, assessment_participation: participation, task: task,
                                       points: nil)
        expect(component_tutor.extract_task_points_participation(task)).to be_nil
      end
    end
  end

  describe "#task_points_participation_input" do
    let!(:task) { create(:assessment_task, assessment: assessment, max_points: 10) }

    before do
      allow(vc_test_controller).to receive(:current_user).and_return(tutor)
      render_inline(component_tutor)
    end

    it "includes the task's id in the input name" do
      html = component_tutor.task_points_participation_input(task, true)
      expect(html).to include("task_points[#{task.id}]")
    end

    it "does not cap the input at the task's max_points, allowing bonus points" do
      html = component_tutor.task_points_participation_input(task, true)
      expect(html).not_to include("max=")
    end

    context "when grading is not allowed" do
      it "disables the input" do
        html = component_tutor.task_points_participation_input(task, false)
        expect(html).to include("disabled")
      end
    end
  end

  describe "#task_points_participation_cell" do
    let!(:task) { create(:assessment_task, assessment: assessment, max_points: 10) }

    before do
      allow(vc_test_controller).to receive(:current_user).and_return(tutor)
      render_inline(component_tutor)
    end

    it "wraps the input in a td with the expected classes" do
      html = component_tutor.task_points_participation_cell(task, true)
      expect(html).to include("task-col")
      expect(html).to include("task_points[#{task.id}]")
    end
  end

  describe "#save_row_button" do
    before do
      allow(vc_test_controller).to receive(:current_user).and_return(tutor)
      render_inline(component_tutor)
    end

    it "names the save button for a reader" do
      button = Nokogiri::HTML.fragment(component_tutor.save_row_button(true)).at_css("button")
      expect(button["aria-label"]).to eq(I18n.t("assessment.grading_tutorial.save_row"))
    end

    it "asks for the right to enter grades, not points, on a talk's row" do
      allow(teacher).to receive_messages(can_enter_grades_in?: true, can_enter_points_in?: false)
      allow(vc_test_controller).to receive(:current_user).and_return(teacher)
      render_inline(component_teacher_talk)

      button = Nokogiri::HTML.fragment(component_teacher_talk.save_row_button(true))
                             .at_css("button")
      expect(button["disabled"]).to be_nil
    end

    context "when grading is not allowed" do
      it "disables the button" do
        html = component_tutor.save_row_button(false)
        expect(html).to include("disabled")
      end
    end
  end

  describe "#refresh_row_button" do
    before do
      allow(vc_test_controller).to receive(:current_user).and_return(tutor)
      render_inline(component_tutor)
    end

    it "names the reload button for a reader" do
      button = Nokogiri::HTML.fragment(component_tutor.refresh_row_button(true)).at_css("button")
      expect(button["aria-label"]).to eq(I18n.t("assessment.grading_tutorial.reload_row"))
    end

    context "when grading is not allowed" do
      it "disables the button" do
        html = component_tutor.refresh_row_button(false)
        expect(html).to include("disabled")
      end
    end
  end

  describe "#grade_numeric" do
    it "returns the participation's grade_numeric" do
      allow(participation).to receive(:grade_numeric).and_return(1.3)
      expect(component_tutor.grade_numeric).to eq(1.3)
    end
  end

  describe "#points_total_display" do
    let(:task) { create(:assessment_task, assessment: assessment, max_points: 10) }

    # Marks are refused before the deadline, so the clock moves past it.
    before { Timecop.travel(3.hours.from_now) }
    after { Timecop.return }

    it "shows the total once a task has a value" do
      create(:assessment_task_point, task: task, assessment_participation: participation,
                                     points: 7.5)
      participation.reload
      allow(vc_test_controller).to receive(:current_user).and_return(tutor)

      render_inline(component_tutor)

      expect(component_tutor.points_total_display)
        .to eq(ActiveSupport::NumberHelper.number_to_rounded(7.5, precision: 2))
    end

    # A row whose points were all taken out again sums to 0, not nil.
    it "shows a dash while no task has a value, whatever the sum says" do
      create(:assessment_task_point, task: task, assessment_participation: participation,
                                     points: nil)
      participation.reload.recompute_points_total!

      expect(participation.points_total).to eq(0)
      expect(component_tutor.points_total_display).to eq("—")
    end
  end

  describe "#grade_display" do
    context "when grade_numeric is blank" do
      before { allow(participation).to receive(:grade_numeric).and_return(nil) }

      it "returns an em-dash" do
        expect(component_tutor.grade_display).to eq("—")
      end
    end

    context "when grade_numeric is present" do
      it "returns the translated grade, falling back to the raw value" do
        expect(component_tutor_talk.grade_display).to eq(1.3)
      end
    end
  end

  describe "#grade_options" do
    it "maps each valid numeric grade to a translated label/value pair" do
      expected = Assessment::GradeEntryService::VALID_GRADES_NUMERIC.map do |g|
        [I18n.t("assessment.grades.#{g}", default: g), g]
      end
      expect(component_tutor_talk.grade_options).to eq(expected)
    end
  end

  describe "#grader_display" do
    it "returns the tutorial_name of the participation's grader" do
      expect(component_tutor_talk.grader_display).to eq(tutor.tutorial_name)
    end
  end

  describe "#graded_display" do
    before do
      allow(vc_test_controller).to receive(:current_user).and_return(tutor)
      render_inline(component_tutor_talk)
    end

    it "names the grader and the date on one line" do
      expect(component_tutor_talk.graded_display).to eq(
        "#{tutor.tutorial_name} · #{I18n.l(participation_talk.graded_at, format: :file_time)}"
      )
    end

    it "says how long ago that was for the tooltip" do
      ago = component_tutor_talk.helpers.time_ago_in_words(participation_talk.graded_at)

      expect(component_tutor_talk.graded_ago)
        .to eq(I18n.t("assessment.grade_talk_row.graded_ago", time: ago))
    end

    it "is nothing while the row is not graded" do
      participation_talk.update!(graded_at: nil, grader: nil)

      expect(component_tutor_talk.graded_display).to be_nil
    end
  end

  describe "a talk's row" do
    let(:row) do
      allow(vc_test_controller).to receive(:current_user).and_return(teacher)
      render_inline(component_teacher_talk)
    end

    it "names the talk in its own cell, linked to the talk" do
      link = row.css("td.talk-col a").first

      expect(link.text.strip).to eq(talk.title)
      expect(link["href"]).to eq("/talks/#{talk.id}/edit")
    end

    it "dates the talk under its title, earliest first" do
      expect(row.css("td.talk-col").text).to include(
        "#{I18n.l(Date.new(2026, 5, 6), format: :concise)}, " \
        "#{I18n.l(Date.new(2026, 5, 20), format: :concise)}"
      )
    end

    it "lets the name filter find the row by the talk as well" do
      expect(row.css("tr").first["data-status-filter-name"])
        .to eq("#{talk.title} #{student.tutorial_name}")
    end
  end

  describe "#can_enter_points?" do
    context "when grading_scope is a Tutorial" do
      context "when current_user is an admin" do
        before do
          allow(vc_test_controller).to receive(:current_user).and_return(admin)
          render_inline(component_tutor)
        end

        it "returns true" do
          expect(component_tutor.can_enter_points?).to eq(true)
        end
      end

      context "when current_user is a tutor for that tutorial" do
        before do
          allow(vc_test_controller).to receive(:current_user).and_return(tutor)
          render_inline(component_tutor)
        end

        it "returns true" do
          expect(component_tutor.can_enter_points?).to eq(true)
        end
      end

      context "when current_user is a student" do
        before do
          allow(vc_test_controller).to receive(:current_user).and_return(student)
          render_inline(component_tutor)
        end

        it "returns false" do
          expect(component_tutor.can_enter_points?).to eq(false)
        end
      end
    end

    context "when grading_scope is a Lecture" do
      context "when current_user is a teacher" do
        before do
          allow(vc_test_controller).to receive(:current_user).and_return(teacher)
          render_inline(component_teacher)
        end

        it "returns true" do
          expect(component_teacher.can_enter_points?).to eq(true)
        end
      end

      context "when current_user is an admin" do
        before do
          allow(vc_test_controller).to receive(:current_user).and_return(admin)
          render_inline(component_teacher)
        end

        it "returns true" do
          expect(component_teacher.can_enter_points?).to eq(true)
        end
      end

      context "when current_user is a tutor in the lecture" do
        before do
          allow(vc_test_controller).to receive(:current_user).and_return(tutor)
          render_inline(component_teacher)
        end

        it "returns false" do
          expect(component_teacher.can_enter_points?).to eq(false)
        end
      end

      context "when current_user is not an admin, not the teacher, and is a student" do
        before do
          allow(vc_test_controller).to receive(:current_user).and_return(student)
          render_inline(component_teacher)
        end

        it "returns false" do
          expect(component_teacher.can_enter_points?).to eq(false)
        end
      end
    end

    context "when grading_scope is not a recognized type" do
      let(:component_unknown) do
        described_class.new(participation: participation,
                            assessment: assessment,
                            grading_scope: "not_a_scope")
      end

      before do
        allow(vc_test_controller).to receive(:current_user).and_return(student)
        render_inline(component_unknown)
      end

      it "does not raise and returns false for a non-admin" do
        expect(component_unknown.can_enter_points?).to eq(false)
      end
    end
  end

  describe "#users_movement_map" do
    it "delegates to and caches the helper's movement map calculation" do
      map = { some: "map" }
      allow(vc_test_controller).to receive(:current_user).and_return(tutor)
      render_inline(component_tutor)

      cache = {}
      allow(component_tutor.helpers).to receive(:users_movement_map_cache).and_return(cache)
      allow(component_tutor.helpers).to receive(:calculate_user_movement_map_assignment)
        .and_return(map)

      expect(component_tutor.users_movement_map).to eq(map)
      component_tutor.users_movement_map
      expect(component_tutor.helpers)
        .to have_received(:calculate_user_movement_map_assignment).once
    end
  end

  describe "#movement_info_for_user" do
    it "delegates to the helper" do
      allow(vc_test_controller).to receive(:current_user).and_return(tutor)
      render_inline(component_tutor)

      allow(component_tutor).to receive(:users_movement_map).and_return(:map)
      allow(component_tutor.helpers).to receive(:movement_info_for_user_assignment)
        .with(student, :map).and_return(:info)

      expect(component_tutor.movement_info_for_user(student)).to eq(:info)
    end
  end

  describe "rendering" do
    before do
      participation
      allow(vc_test_controller).to receive(:current_user).and_return(tutor)
      render_inline(component_tutor)
    end

    it "renders the participation row" do
      expect(rendered_content).to include(component_tutor.row_id)
    end
  end

  describe "rendering save/refresh urls" do
    before do
      allow(vc_test_controller).to receive(:current_user).and_return(tutor)
      render_inline(component_tutor)
    end

    it "posts the row's points to its own participation" do
      expect(rendered_content).to include("/participations/#{participation.id}/point_participation")
      expect(rendered_content)
        .to include("/participations/#{participation.id}/refresh_point_participation")
    end
  end

  describe "the hand-in column" do
    before { allow(vc_test_controller).to receive(:current_user).and_return(tutor) }

    it "offers to record a paper hand-in on a row nothing was handed in for" do
      participation.update!(submitted_at: nil)
      render_inline(component_tutor)

      expect(rendered_content).to include(I18n.t("assessment.grading_tutorial.paper_hand_in"))
      expect(rendered_content).to include(
        I18n.t("student_performance.records.columns.not_submitted")
      )
    end

    it "offers to take a paper hand-in back while no points sit on it" do
      participation.update!(submitted_at: 1.day.ago)
      render_inline(component_tutor)

      expect(rendered_content)
        .to include(I18n.t("assessment.grading_tutorial.paper_hand_in_remove"))
      expect(rendered_content).to include(
        I18n.t("student_performance.records.columns.pending_grading")
      )
    end

    it "keeps a paper hand-in that carries points" do
      task = create(:assessment_task, assessment: assessment)
      participation.update!(submitted_at: 1.day.ago)
      Timecop.travel(3.hours.from_now) do
        create(:assessment_task_point, task: task, points: 3,
                                       assessment_participation: participation)
      end
      render_inline(described_class.new(participation: participation.reload,
                                        assessment: assessment, grading_scope: tutorial))

      expect(rendered_content).to include(I18n.t("assessment.grading_tutorial.paper_hand_in_kept"))
      expect(rendered_content).not_to include("remove_participated")
    end

    it "draws a row for somebody without a participation yet, with nothing to type into" do
      unsaved = Assessment::Participation.new(assessment: assessment, user: student,
                                              tutorial: tutorial)
      component = described_class.new(participation: unsaved, assessment: assessment,
                                      grading_scope: tutorial)
      render_inline(component)

      expect(component.row_id).to eq("points-participation-row-user-#{student.id}")
      expect(component.points_enterable?).to be(false)
      expect(rendered_content).to include(I18n.t("assessment.grading_tutorial.paper_hand_in"))
      expect(rendered_content).not_to include("point_participation")
    end

    # Points go where the sheet is: somebody who moved into this group after
    # handing in elsewhere is marked there, not here.
    it "locks a row whose sheet another group holds, naming that group's tutors" do
      elsewhere = create(:tutorial, lecture: lecture, title: "Friday")
      elsewhere.add_tutor(create(:confirmed_user, first_name: "Ada", last_name: "Lovelace"))
      participation.update!(tutorial: elsewhere)
      component = described_class.new(participation: participation, assessment: assessment,
                                      grading_scope: tutorial)
      render_inline(component)

      expect(component.elsewhere?).to be(true)
      expect(component.points_enterable?).to be(false)
      expect(rendered_content).not_to include(I18n.t("assessment.grading_tutorial.paper_hand_in"))
      expect(rendered_content).to include(
        I18n.t("assessment.grading_tutorial.held_by", tutorial: "Friday (Ada Lovelace)")
      )
    end

    it "lets the lecturer's table mark anybody" do
      elsewhere = create(:tutorial, lecture: lecture)
      participation.update!(tutorial: elsewhere)
      component = described_class.new(participation: participation, assessment: assessment,
                                      grading_scope: lecture)

      expect(component.elsewhere?).to be(false)
      expect(component.points_enterable?).to be(true)
    end

    it "tells the tutor to record a paper sheet first" do
      assessment.update_column(:requires_submission, false) # rubocop:disable Rails/SkipsModelValidations
      participation.update!(submitted_at: nil)
      render_inline(described_class.new(participation: participation.reload,
                                        assessment: assessment.reload, grading_scope: tutorial))

      expect(rendered_content).to include(I18n.t("assessment.grading_tutorial.record_first"))
    end

    it "opens the points only once the sheet is marked as handed in" do
      participation.update!(submitted_at: nil)
      component = described_class.new(participation: participation, assessment: assessment,
                                      grading_scope: tutorial)

      expect(component.points_enterable?).to be(false)
      participation.update!(submitted_at: 1.day.ago)
      expect(component.points_enterable?).to be(true)
    end

    it "offers nothing on an excused row" do
      participation.update!(submitted_at: nil)
      participation.update!(status: :exempt)
      component = described_class.new(participation: participation, assessment: assessment,
                                      grading_scope: tutorial)
      render_inline(component)

      expect(component.points_enterable?).to be(false)
      expect(rendered_content).not_to include(I18n.t("assessment.grading_tutorial.paper_hand_in"))
      expect(rendered_content).to include(I18n.t("student_performance.records.columns.exempt"))
    end
  end

  describe "the upload on a student's behalf" do
    let(:offer) { I18n.t("assessment.grading_tutorial.upload_hand_in") }

    before do
      participation.update!(submitted_at: nil)
      allow(vc_test_controller).to receive(:current_user).and_return(tutor)
    end

    it "is offered to the group's tutor once the grace period is over" do
      Timecop.travel(3.hours.from_now) { render_inline(component_tutor) }

      expect(rendered_content).to include(offer)
    end

    it "is not offered while the students can still upload" do
      render_inline(component_tutor)

      expect(rendered_content).not_to include(offer)
    end

    it "is not offered on a test" do
      test = create(:assignment, :expired, lecture: lecture, kind: :test)
      row = create(:assessment_participation, assessment: test.assessment, user: student,
                                              tutorial: tutorial)
      render_inline(described_class.new(participation: row, assessment: test.assessment,
                                        grading_scope: tutorial))

      expect(rendered_content).not_to include(offer)
    end

    it "is not offered for somebody who has left the lecture" do
      create(:lecture_membership, user: student, lecture: lecture).exclude!(by: student)
      Timecop.travel(3.hours.from_now) { render_inline(component_tutor) }

      expect(rendered_content).not_to include(offer)
    end
  end

  describe "the exemption button" do
    let(:offer) { I18n.t("assessment.grading_exam.mark_exempt") }
    let(:take_back) { I18n.t("assessment.grading_exam.remove_exempt") }

    before do
      participation.update!(submitted_at: nil)
      allow(vc_test_controller).to receive(:current_user).and_return(teacher)
    end

    it "is offered on a due sheet nothing came in for" do
      Timecop.travel(3.hours.from_now) { render_inline(component_teacher) }

      expect(rendered_content).to include(offer)
    end

    it "is not offered before the sheet is due" do
      render_inline(component_teacher)

      expect(rendered_content).not_to include(offer)
    end

    it "is not offered once the sheet was handed in" do
      participation.update!(submitted_at: 1.day.ago)
      Timecop.travel(3.hours.from_now) { render_inline(component_teacher) }

      expect(rendered_content).not_to include(offer)
    end

    it "is not offered to a tutor" do
      allow(vc_test_controller).to receive(:current_user).and_return(tutor)
      Timecop.travel(3.hours.from_now) { render_inline(component_tutor) }

      expect(rendered_content).not_to include(offer)
    end

    it "offers to take an exemption back" do
      participation.update!(status: :exempt)
      render_inline(component_teacher)

      expect(rendered_content).to include(take_back)
    end

    it "offers nothing once the student has left the lecture" do
      participation.update!(status: :exempt)
      create(:lecture_membership, user: student, lecture: lecture).exclude!(by: student)
      render_inline(component_teacher)

      expect(rendered_content).not_to include(take_back)
    end

    it "is offered on a test somebody missed" do
      test = create(:assignment, :expired, lecture: lecture, kind: :test)
      row = create(:assessment_participation, assessment: test.assessment, user: student,
                                              tutorial: tutorial, status: :absent)
      render_inline(described_class.new(participation: row, assessment: test.assessment,
                                        grading_scope: lecture))

      expect(rendered_content).to include(offer)
    end
  end

  def helpers_time_ago(time)
    ActionController::Base.helpers.time_ago_in_words(time)
  end
end
