require "rails_helper"

RSpec.describe(StudentPerformance::ComputationService) do
  let(:lecture) { FactoryBot.create(:lecture, :released_for_all) }
  let(:user) { FactoryBot.create(:confirmed_user) }

  before do
    FactoryBot.create(:lecture_membership, user: user, lecture: lecture)
  end

  describe "#compute_and_upsert_record_for" do
    subject(:compute) { described_class.new(lecture: lecture).compute_and_upsert_record_for(user) }

    context "when user has no assessment participations" do
      it "creates a record with zero points" do
        compute
        record = StudentPerformance::Record.find_by(lecture: lecture, user: user)
        expect(record.points_total_materialized).to eq(0)
      end

      it "sets points_max to zero when no assessments exist" do
        compute
        record = StudentPerformance::Record.find_by(lecture: lecture, user: user)
        expect(record.points_max_materialized).to eq(0)
      end

      it "sets percentage to nil when points_max is zero" do
        compute
        record = StudentPerformance::Record.find_by(lecture: lecture, user: user)
        expect(record.percentage_materialized).to be_nil
      end

      it "sets empty achievements_met_ids" do
        compute
        record = StudentPerformance::Record.find_by(lecture: lecture, user: user)
        expect(record.achievements_met_ids).to eq([])
      end
    end

    context "when user is no longer a lecture member" do
      before do
        lecture.lecture_memberships.where(user: user).delete_all
      end

      it "does not recreate a performance record" do
        expect { compute }
          .not_to change(StudentPerformance::Record, :count)
      end
    end

    context "when user has participations with task points" do
      let(:assignment) do
        FactoryBot.create(:assignment, :expired, :with_lecture, lecture: lecture)
      end
      let(:assessment) do
        FactoryBot.create(:assessment, :with_points, assessable: assignment,
                                                     lecture: lecture)
      end

      let!(:task1) { FactoryBot.create(:assessment_task, assessment: assessment, max_points: 10) }
      let!(:task2) { FactoryBot.create(:assessment_task, assessment: assessment, max_points: 20) }

      let!(:participation) do
        FactoryBot.create(:assessment_participation, :reviewed,
                          assessment: assessment, user: user)
      end

      let!(:tp1) do
        FactoryBot.create(:assessment_task_point, task: task1,
                                                  assessment_participation: participation,
                                                  points: 8)
      end

      let!(:tp2) do
        FactoryBot.create(:assessment_task_point, task: task2,
                                                  assessment_participation: participation,
                                                  points: 15)
      end

      it "aggregates points_total from task points" do
        compute
        record = StudentPerformance::Record.find_by(lecture: lecture, user: user)
        expect(record.points_total_materialized).to eq(23)
      end

      it "computes points_max from task max_points" do
        compute
        record = StudentPerformance::Record.find_by(lecture: lecture, user: user)
        expect(record.points_max_materialized).to eq(30)
      end

      it "computes percentage correctly" do
        compute
        record = StudentPerformance::Record.find_by(lecture: lecture, user: user)
        expect(record.percentage_materialized).to be_within(0.01).of(76.67)
      end

      it "sets computed_at" do
        compute
        record = StudentPerformance::Record.find_by(lecture: lecture, user: user)
        expect(record.computed_at).to be_within(1.second).of(Time.current)
      end
    end

    context "when the points come to a thousand percent or more" do
      let(:assignment) do
        FactoryBot.create(:assignment, :expired, :with_lecture, lecture: lecture)
      end
      let(:assessment) do
        FactoryBot.create(:assessment, :with_points, assessable: assignment, lecture: lecture)
      end
      let(:task) { FactoryBot.create(:assessment_task, assessment: assessment, max_points: 1) }
      let(:participation) do
        FactoryBot.create(:assessment_participation, :reviewed,
                          assessment: assessment, user: user)
      end

      before do
        FactoryBot.create(:assessment_task_point, task: task,
                                                  assessment_participation: participation,
                                                  points: 25)
      end

      it "stores the percentage" do
        compute
        record = StudentPerformance::Record.find_by(lecture: lecture, user: user)
        expect(record.percentage_materialized).to eq(2500)
      end
    end

    context "with multiple assessments" do
      let(:assignment1) do
        FactoryBot.create(:assignment, :expired, :with_lecture, lecture: lecture)
      end
      let(:assignment2) do
        FactoryBot.create(:assignment, :expired, :with_lecture, lecture: lecture)
      end

      let(:assessment1) do
        FactoryBot.create(:assessment, :with_points, assessable: assignment1,
                                                     lecture: lecture)
      end

      let(:assessment2) do
        FactoryBot.create(:assessment, :with_points, assessable: assignment2,
                                                     lecture: lecture)
      end

      let!(:task_a) { FactoryBot.create(:assessment_task, assessment: assessment1, max_points: 10) }
      let!(:task_b) { FactoryBot.create(:assessment_task, assessment: assessment2, max_points: 40) }

      let!(:participation1) do
        FactoryBot.create(:assessment_participation, :reviewed,
                          assessment: assessment1, user: user)
      end

      let!(:participation2) do
        FactoryBot.create(:assessment_participation, :reviewed,
                          assessment: assessment2, user: user)
      end

      let!(:tp_a) do
        FactoryBot.create(:assessment_task_point, task: task_a,
                                                  assessment_participation: participation1,
                                                  points: 7)
      end

      let!(:tp_b) do
        FactoryBot.create(:assessment_task_point, task: task_b,
                                                  assessment_participation: participation2,
                                                  points: 30)
      end

      it "sums points across all assessments" do
        compute
        record = StudentPerformance::Record.find_by(lecture: lecture, user: user)
        expect(record.points_total_materialized).to eq(37)
        expect(record.points_max_materialized).to eq(50)
        expect(record.percentage_materialized).to be_within(0.01).of(74.0)
      end
    end

    context "with a sheet and a test" do
      let(:sheet) do
        FactoryBot.create(:assignment, :expired, :with_lecture, lecture: lecture)
      end
      let(:written_test) do
        FactoryBot.create(:assignment, :expired, :with_lecture, lecture: lecture,
                                                                kind: :test)
      end

      before do
        { sheet => [20, 12], written_test => [10, 4] }.each do |assignment, (max, points)|
          task = FactoryBot.create(:assessment_task, assessment: assignment.assessment,
                                                     max_points: max)
          participation = FactoryBot.create(:assessment_participation, :reviewed,
                                            assessment: assignment.assessment, user: user)
          FactoryBot.create(:assessment_task_point, task: task, points: points,
                                                    assessment_participation: participation)
        end
      end

      it "counts both towards the points total" do
        compute
        record = StudentPerformance::Record.find_by(lecture: lecture, user: user)
        expect(record.points_total_materialized).to eq(16)
        expect(record.points_max_materialized).to eq(30)
      end

      it "writes down the test as passed or failed once it carries a passing threshold" do
        compute
        record = StudentPerformance::Record.find_by(lecture: lecture, user: user)
        expect(record.tests_passed_ids).to eq([])
        expect(record.tests_failed_ids).to eq([])

        written_test.update!(passing_points: 4)
        expect(record.reload.tests_passed_ids).to eq([written_test.id])

        written_test.update!(passing_points: 5)
        expect(record.reload.tests_passed_ids).to eq([])
        expect(record.tests_failed_ids).to eq([written_test.id])
      end

      it "keeps a test the student was excused from apart, and counts an absence as failed" do
        excused, missed = [:exempt, :absent].map do |status|
          test = FactoryBot.create(:assignment, :expired, :with_lecture,
                                   lecture: lecture, kind: :test, passing_points: 5)
          FactoryBot.create(:assessment_participation, status,
                            assessment: test.assessment, user: user)
          test
        end

        compute
        record = StudentPerformance::Record.find_by(lecture: lecture, user: user)
        expect(record.tests_passed_ids).to eq([])
        expect(record.tests_excused_ids).to eq([excused.id])
        expect(record.tests_failed_ids).to eq([missed.id])
      end

      it "still writes the verdict down where the tests are kept out of the points total" do
        lecture.update!(tests_in_points_total: false)
        written_test.update!(passing_points: 4)

        record = StudentPerformance::Record.find_by(lecture: lecture, user: user)
        expect(record.points_max_materialized).to eq(20)
        expect(record.tests_passed_ids).to eq([written_test.id])
      end

      it "leaves the test out where the lecture keeps tests out of the total" do
        lecture.update!(tests_in_points_total: false)

        compute
        record = StudentPerformance::Record.find_by(lecture: lecture, user: user)
        expect(record.points_total_materialized).to eq(12)
        expect(record.points_max_materialized).to eq(20)
        expect(record.percentage_materialized).to eq(60)
      end
    end

    context "with a point-bearing assessment on something other than an assignment" do
      let(:assignment) do
        FactoryBot.create(:assignment, :expired, :with_lecture, lecture: lecture)
      end
      let(:assessment) do
        FactoryBot.create(:assessment, :with_points, assessable: assignment,
                                                     lecture: lecture)
      end
      let!(:task) do
        FactoryBot.create(:assessment_task, assessment: assessment, max_points: 10)
      end

      let(:achievement) { FactoryBot.create(:achievement, lecture: lecture) }
      let(:other_assessment) do
        FactoryBot.create(:assessment, :with_points, assessable: achievement,
                                                     lecture: lecture)
      end
      let!(:other_task) do
        FactoryBot.create(:assessment_task, assessment: other_assessment,
                                            max_points: 90)
      end

      it "leaves it out of the denominator" do
        compute
        record = StudentPerformance::Record.find_by(lecture: lecture, user: user)

        expect(record.points_max_materialized).to eq(10)
      end
    end

    context "when called twice (upsert)" do
      let(:assignment) do
        FactoryBot.create(:assignment, :expired, :with_lecture, lecture: lecture)
      end
      let(:assessment) do
        FactoryBot.create(:assessment, :with_points, assessable: assignment, lecture: lecture)
      end

      let!(:task1) { FactoryBot.create(:assessment_task, assessment: assessment, max_points: 10) }
      let!(:task2) { FactoryBot.create(:assessment_task, assessment: assessment, max_points: 20) }

      let!(:participation) do
        FactoryBot.create(:assessment_participation, :reviewed,
                          assessment: assessment, user: user)
      end

      it "updates the existing record instead of creating a duplicate" do
        FactoryBot.create(:assessment_task_point, task: task1,
                                                  assessment_participation: participation,
                                                  points: 5)

        described_class.new(lecture: lecture).compute_and_upsert_record_for(user)
        expect(StudentPerformance::Record.where(lecture: lecture, user: user).count).to eq(1)

        record = StudentPerformance::Record.find_by(lecture: lecture, user: user)
        expect(record.points_total_materialized).to eq(5)

        FactoryBot.create(:assessment_task_point, task: task2,
                                                  assessment_participation: participation,
                                                  points: 13)

        described_class.new(lecture: lecture).compute_and_upsert_record_for(user)
        expect(StudentPerformance::Record.where(lecture: lecture, user: user).count).to eq(1)

        record.reload
        expect(record.points_total_materialized).to eq(18)
      end
    end

    context "when participation is pending" do
      let(:assignment) do
        FactoryBot.create(:assignment, :expired, :with_lecture, lecture: lecture)
      end
      let(:assessment) do
        FactoryBot.create(:assessment, :with_points, assessable: assignment,
                                                     lecture: lecture)
      end

      let!(:task) { FactoryBot.create(:assessment_task, assessment: assessment, max_points: 10) }

      let!(:participation) do
        FactoryBot.create(:assessment_participation, :pending,
                          assessment: assessment, user: user)
      end

      let!(:tp) do
        FactoryBot.create(:assessment_task_point, task: task,
                                                  assessment_participation: participation,
                                                  points: 8)
      end

      it "excludes pending task points from points_total" do
        compute
        record = StudentPerformance::Record.find_by(lecture: lecture, user: user)
        expect(record.points_total_materialized).to eq(0)
      end

      it "still includes the assessment in points_max" do
        compute
        record = StudentPerformance::Record.find_by(lecture: lecture, user: user)
        expect(record.points_max_materialized).to eq(10)
      end
    end

    context "when participation is exempt" do
      let(:assignment1) do
        FactoryBot.create(:assignment, :expired, :with_lecture, lecture: lecture)
      end
      let(:assignment2) do
        FactoryBot.create(:assignment, :expired, :with_lecture, lecture: lecture)
      end

      let(:assessment1) do
        FactoryBot.create(:assessment, :with_points, assessable: assignment1,
                                                     lecture: lecture)
      end

      let(:assessment2) do
        FactoryBot.create(:assessment, :with_points, assessable: assignment2,
                                                     lecture: lecture)
      end

      let!(:task1) { FactoryBot.create(:assessment_task, assessment: assessment1, max_points: 20) }
      let!(:task2) { FactoryBot.create(:assessment_task, assessment: assessment2, max_points: 30) }

      let!(:reviewed_participation) do
        FactoryBot.create(:assessment_participation, :reviewed,
                          assessment: assessment1, user: user)
      end

      let!(:exempt_participation) do
        FactoryBot.create(:assessment_participation, :exempt,
                          assessment: assessment2, user: user)
      end

      let!(:tp) do
        FactoryBot.create(:assessment_task_point, task: task1,
                                                  assessment_participation: reviewed_participation,
                                                  points: 15)
      end

      it "excludes exempt assessment from points_max" do
        compute
        record = StudentPerformance::Record.find_by(lecture: lecture, user: user)
        expect(record.points_max_materialized).to eq(20)
      end

      it "computes percentage without the exempt assessment" do
        compute
        record = StudentPerformance::Record.find_by(lecture: lecture, user: user)
        expect(record.percentage_materialized).to be_within(0.01).of(75.0)
      end
    end

    # A sheet that was handed in but is not fully marked contributes nothing to
    # the total while still sitting in the maximum; what is with the tutor is
    # read off the clock by `DuePoints`, not stored here.
    describe "a sheet handed in and not marked" do
      let(:marked_assignment) do
        FactoryBot.create(:assignment, :expired, :with_lecture, lecture: lecture)
      end
      let(:unmarked_assignment) do
        FactoryBot.create(:assignment, :expired, :with_lecture, lecture: lecture)
      end
      let(:marked) do
        FactoryBot.create(:assessment, :with_points, assessable: marked_assignment,
                                                     lecture: lecture)
      end
      let(:unmarked) do
        FactoryBot.create(:assessment, :with_points, assessable: unmarked_assignment,
                                                     lecture: lecture)
      end

      let!(:marked_task) do
        FactoryBot.create(:assessment_task, assessment: marked, max_points: 20)
      end
      let!(:unmarked_task) do
        FactoryBot.create(:assessment_task, assessment: unmarked, max_points: 30)
      end

      let!(:marked_participation) do
        FactoryBot.create(:assessment_participation, :reviewed,
                          assessment: marked, user: user)
      end
      let!(:tp) do
        FactoryBot.create(:assessment_task_point, task: marked_task,
                                                  assessment_participation: marked_participation,
                                                  points: 15)
      end

      let(:record) do
        compute
        StudentPerformance::Record.find_by(lecture: lecture, user: user)
      end

      it "leaves the total and the maximum alone" do
        FactoryBot.create(:assessment_participation, :submitted,
                          assessment: unmarked, user: user)

        expect(record.points_total_materialized).to eq(15)
        expect(record.points_max_materialized).to eq(50)
      end
    end

    context "when assessment has no participation record" do
      let(:assignment1) do
        FactoryBot.create(:assignment, :expired, :with_lecture, lecture: lecture)
      end
      let(:assignment2) do
        FactoryBot.create(:assignment, :expired, :with_lecture, lecture: lecture)
      end

      let(:assessment1) do
        FactoryBot.create(:assessment, :with_points, assessable: assignment1,
                                                     lecture: lecture)
      end

      let(:assessment2) do
        FactoryBot.create(:assessment, :with_points, assessable: assignment2,
                                                     lecture: lecture)
      end

      before do
        FactoryBot.create(:assessment_task, assessment: assessment1, max_points: 10)
        FactoryBot.create(:assessment_task, assessment: assessment2, max_points: 20)

        FactoryBot.create(:assessment_participation, :reviewed,
                          assessment: assessment1, user: user)
      end

      it "still includes the assessment in points_max" do
        compute
        record = StudentPerformance::Record.find_by(lecture: lecture, user: user)
        expect(record.points_max_materialized).to eq(30)
      end
    end
  end

  describe "#compute_and_upsert_all_records!" do
    let(:user2) { FactoryBot.create(:confirmed_user) }
    let(:assignment) do
      FactoryBot.create(:assignment, :expired, :with_lecture, lecture: lecture)
    end
    let(:assessment) do
      FactoryBot.create(:assessment, :with_points, assessable: assignment, lecture: lecture)
    end

    let!(:task) { FactoryBot.create(:assessment_task, assessment: assessment, max_points: 20) }

    before do
      FactoryBot.create(:lecture_membership, user: user2, lecture: lecture)

      p1 = FactoryBot.create(:assessment_participation, :reviewed,
                             assessment: assessment, user: user)
      FactoryBot.create(:assessment_task_point, task: task,
                                                assessment_participation: p1,
                                                points: 15)

      p2 = FactoryBot.create(:assessment_participation, :reviewed,
                             assessment: assessment, user: user2)
      FactoryBot.create(:assessment_task_point, task: task,
                                                assessment_participation: p2,
                                                points: 10)
    end

    it "creates records for all lecture members" do
      described_class.new(lecture: lecture).compute_and_upsert_all_records!
      expect(StudentPerformance::Record.where(lecture: lecture).count).to eq(2)
    end

    it "computes correct points per user" do
      described_class.new(lecture: lecture).compute_and_upsert_all_records!

      record1 = StudentPerformance::Record.find_by(lecture: lecture, user: user)
      record2 = StudentPerformance::Record.find_by(lecture: lecture, user: user2)

      expect(record1.points_total_materialized).to eq(15)
      expect(record2.points_total_materialized).to eq(10)
    end
  end

  describe "achievement evaluation" do
    describe "#compute_and_upsert_record_for" do
      context "with a boolean achievement" do
        let!(:achievement) do
          FactoryBot.create(:achievement, :boolean, lecture: lecture)
        end

        it "filters single-user achievement lookups to the requested user" do
          allow(Assessment::Participation).to receive(:where).and_call_original
          expect(Assessment::Participation)
            .to receive(:where)
            .with(assessment_id: [achievement.assessment.id], user_id: user.id)
            .and_call_original

          described_class.new(lecture: lecture)
                         .compute_and_upsert_record_for(user)
        end

        it "includes met achievement id when grade_text is pass" do
          participation = achievement.assessment
                                     .assessment_participations
                                     .find_by(user: user)
          participation.update!(grade_text: "pass")

          described_class.new(lecture: lecture)
                         .compute_and_upsert_record_for(user)

          record = StudentPerformance::Record
                   .find_by(lecture: lecture, user: user)
          expect(record.achievements_met_ids).to include(achievement.id)
          expect(record.achievements_ungraded_ids)
            .not_to include(achievement.id)
        end

        # Failing is a decision, not an absence of one. Landing in the ungraded
        # list instead would tell eligibility to wait for a grade that is
        # already there, and the decision would never resolve.
        it "excludes achievement when grade_text is fail" do
          participation = achievement.assessment
                                     .assessment_participations
                                     .find_by(user: user)
          participation.update!(grade_text: "fail")

          described_class.new(lecture: lecture)
                         .compute_and_upsert_record_for(user)

          record = StudentPerformance::Record
                   .find_by(lecture: lecture, user: user)
          expect(record.achievements_met_ids).not_to include(achievement.id)
          expect(record.achievements_ungraded_ids)
            .not_to include(achievement.id)
        end

        # A certificate stands in for the achievement: excused is met, whatever
        # value the row held before, and it is not waiting for one either.
        it "counts an exemption as met, over a value that says otherwise" do
          participation = achievement.assessment
                                     .assessment_participations
                                     .find_by(user: user)
          participation.update!(grade_text: "fail", status: :exempt)
          record = StudentPerformance::Record.find_by(lecture: lecture, user: user)

          # One person and everybody read the rows through different queries.
          described_class.new(lecture: lecture).compute_and_upsert_record_for(user)
          expect(record.reload.achievements_met_ids).to include(achievement.id)
          expect(record.achievements_ungraded_ids).not_to include(achievement.id)

          record.update!(achievements_met_ids: [], achievements_ungraded_ids: [achievement.id])
          described_class.new(lecture: lecture).compute_and_upsert_all_records!
          expect(record.reload.achievements_met_ids).to include(achievement.id)
          expect(record.achievements_ungraded_ids).not_to include(achievement.id)
        end
      end

      context "with a numeric achievement" do
        let!(:achievement) do
          FactoryBot.create(:achievement, :numeric, lecture: lecture)
        end

        it "includes met achievement when value meets threshold" do
          participation = achievement.assessment
                                     .assessment_participations
                                     .find_by(user: user)
          participation.update!(grade_text: "15")

          described_class.new(lecture: lecture)
                         .compute_and_upsert_record_for(user)

          record = StudentPerformance::Record
                   .find_by(lecture: lecture, user: user)
          expect(record.achievements_met_ids).to include(achievement.id)
        end

        it "excludes achievement when value is below threshold" do
          participation = achievement.assessment
                                     .assessment_participations
                                     .find_by(user: user)
          participation.update!(grade_text: "5")

          described_class.new(lecture: lecture)
                         .compute_and_upsert_record_for(user)

          record = StudentPerformance::Record
                   .find_by(lecture: lecture, user: user)
          expect(record.achievements_met_ids).not_to include(achievement.id)
        end

        it "includes met achievement when decimal value meets decimal threshold" do
          achievement.update!(threshold: 12.5)
          participation = achievement.assessment
                                     .assessment_participations
                                     .find_by(user: user)
          participation.update!(grade_text: "12.6")

          described_class.new(lecture: lecture)
                         .compute_and_upsert_record_for(user)

          record = StudentPerformance::Record
                   .find_by(lecture: lecture, user: user)
          expect(record.achievements_met_ids).to include(achievement.id)
        end
      end

      context "with unmarked achievement" do
        let!(:achievement) do
          FactoryBot.create(:achievement, :boolean, lecture: lecture)
        end

        it "returns empty achievements_met_ids" do
          described_class.new(lecture: lecture)
                         .compute_and_upsert_record_for(user)

          record = StudentPerformance::Record
                   .find_by(lecture: lecture, user: user)
          expect(record.achievements_met_ids).to eq([])
        end

        it "includes achievement in achievements_ungraded_ids" do
          described_class.new(lecture: lecture)
                         .compute_and_upsert_record_for(user)

          record = StudentPerformance::Record
                   .find_by(lecture: lecture, user: user)
          expect(record.achievements_ungraded_ids)
            .to include(achievement.id)
        end
      end

      context "with multiple achievements" do
        let!(:bool_achievement) do
          FactoryBot.create(:achievement, :boolean, lecture: lecture)
        end
        let!(:numeric_achievement) do
          FactoryBot.create(:achievement, :numeric, lecture: lecture)
        end

        it "returns only met achievement ids" do
          bool_p = bool_achievement.assessment
                                   .assessment_participations
                                   .find_by(user: user)
          bool_p.update!(grade_text: "pass")

          num_p = numeric_achievement.assessment
                                     .assessment_participations
                                     .find_by(user: user)
          num_p.update!(grade_text: "5")

          described_class.new(lecture: lecture)
                         .compute_and_upsert_record_for(user)

          record = StudentPerformance::Record
                   .find_by(lecture: lecture, user: user)
          expect(record.achievements_met_ids)
            .to include(bool_achievement.id)
          expect(record.achievements_met_ids)
            .not_to include(numeric_achievement.id)
        end
      end
    end

    describe "#compute_and_upsert_all_records!" do
      let(:user2) { FactoryBot.create(:confirmed_user) }

      before do
        FactoryBot.create(:lecture_membership,
                          user: user2, lecture: lecture)
      end

      context "with achievements" do
        let!(:achievement) do
          FactoryBot.create(:achievement, :boolean, lecture: lecture)
        end

        it "evaluates achievements per user in bulk" do
          p1 = achievement.assessment
                          .assessment_participations
                          .find_by(user: user)
          p1.update!(grade_text: "pass")

          p2 = achievement.assessment
                          .assessment_participations
                          .find_by(user: user2)
          p2.update!(grade_text: "fail")

          described_class.new(lecture: lecture)
                         .compute_and_upsert_all_records!

          r1 = StudentPerformance::Record
               .find_by(lecture: lecture, user: user)
          r2 = StudentPerformance::Record
               .find_by(lecture: lecture, user: user2)

          expect(r1.achievements_met_ids).to include(achievement.id)
          expect(r2.achievements_met_ids).not_to include(achievement.id)
        end
      end
    end
  end
end
