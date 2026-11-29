require "rails_helper"

RSpec.describe(Assessment::TaskPoint, type: :model) do
  describe "factory" do
    it "creates a valid default task point" do
      task_point = FactoryBot.create(:assessment_task_point)
      expect(task_point).to be_valid
    end

    it "creates a task point with grader" do
      task_point = FactoryBot.create(:assessment_task_point, :with_grader)
      expect(task_point.grader).to be_present
    end

    it "creates a task point with submission" do
      task_point = FactoryBot.create(:assessment_task_point, :with_submission)
      expect(task_point.submission).to be_present
    end

    it "creates a task point with bonus points" do
      task_point = FactoryBot.create(:assessment_task_point, :bonus_points)
      expect(task_point.points).to be > task_point.task.max_points
    end
  end

  describe "validations" do
    context "when task and participation belong to same assessment" do
      let(:assessment) { FactoryBot.create(:assessment, :gradable, requires_points: true) }
      let(:task) { FactoryBot.create(:assessment_task, assessment: assessment) }
      let(:participation) { FactoryBot.create(:assessment_participation, assessment: assessment) }

      it "is valid" do
        task_point = FactoryBot.build(:assessment_task_point,
                                      task: task,
                                      assessment_participation: participation)
        expect(task_point).to be_valid
      end
    end

    context "when task and participation belong to different assessments" do
      let(:assessment1) { FactoryBot.create(:assessment, :gradable, requires_points: true) }
      let(:assessment2) { FactoryBot.create(:assessment, :gradable, requires_points: true) }
      let(:task) { FactoryBot.create(:assessment_task, assessment: assessment1) }
      let(:participation) { FactoryBot.create(:assessment_participation, assessment: assessment2) }

      it "is invalid" do
        task_point = FactoryBot.build(:assessment_task_point,
                                      task: task,
                                      assessment_participation: participation)
        expect(task_point).not_to be_valid
        expect(task_point.errors[:base]).to include(
          I18n.t("activerecord.errors.models.assessment/" \
                 "task_point.attributes.base.assessment_mismatch")
        )
      end
    end

    it "requires points >= 0" do
      task_point = FactoryBot.build(:assessment_task_point, points: -1)
      expect(task_point).not_to be_valid
      expect(task_point.errors[:points]).to be_present
    end

    it "accepts zero points" do
      task_point = FactoryBot.build(:assessment_task_point, points: 0)
      expect(task_point).to be_valid
    end

    it "accepts bonus points exceeding task maximum" do
      task_point = FactoryBot.build(:assessment_task_point)
      task_point.task.max_points = 10
      task_point.points = 12
      expect(task_point).to be_valid
    end

    it "refuses points from the limit on" do
      task_point = FactoryBot.build(:assessment_task_point,
                                    points: Assessment::TaskPoint::POINTS_LIMIT)
      expect(task_point).not_to be_valid
      expect(task_point.errors[:points]).to be_present
    end

    it "allows nil points" do
      task_point = FactoryBot.build(:assessment_task_point, points: nil)
      expect(task_point).to be_valid
    end
  end

  describe "performance record recomputation" do
    let(:task_point) { FactoryBot.create(:assessment_task_point) }
    let(:participation) { task_point.assessment_participation }
    let(:service) do
      instance_double(StudentPerformance::ComputationService,
                      compute_and_upsert_record_for: true,
                      compute_and_upsert_all_records!: true)
    end

    before do
      allow(StudentPerformance::ComputationService)
        .to receive(:new)
        .with(lecture: participation.assessment.lecture)
        .and_return(service)
    end
    it "refreshes points_total when a task point is destroyed" do
      other_task = FactoryBot.create(:assessment_task,
                                     assessment: participation.assessment)
      other_point = FactoryBot.create(:assessment_task_point,
                                      task: other_task,
                                      assessment_participation: participation)

      expect { other_point.destroy! }
        .to change { participation.reload.points_total }
        .to(task_point.points)
    end

    it "leaves no total once the last task point is gone" do
      task_point.destroy!

      expect(participation.reload.points_total).to be_nil
      expect(Assessment::Participation.with_grading_data).not_to include(participation)
    end

    it "refreshes points_total even when participation validations are closed" do
      # rubocop:disable Rails/SkipsModelValidations
      participation.update_column(:points_total, nil)
      # rubocop:enable Rails/SkipsModelValidations
      allow_any_instance_of(Assessment::Assessment)
        .to receive(:grading_open?).and_return(false)

      task_point.send(:refresh_participation_points_total)

      expect(participation.reload.points_total).to eq(task_point.points)
    end
  end

  describe "the grading lifecycle guard" do
    def task_point_for(assessment)
      task = FactoryBot.create(:assessment_task, assessment: assessment)
      participation = FactoryBot.create(:assessment_participation, assessment: assessment)
      FactoryBot.build(:assessment_task_point, task: task,
                                               assessment_participation: participation,
                                               points: 5)
    end

    it "rejects points while the assignment can still be submitted to" do
      # The default assignment factory puts the deadline 30 days out.
      assessment = FactoryBot.create(:assessment, requires_points: true)
      task_point = task_point_for(assessment)

      expect(task_point).not_to be_valid
      expect(task_point.errors.of_kind?(:base, :early_grading_not_allowed)).to be(true)
    end

    it "accepts points once the deadline and the grace period have passed" do
      assessment = FactoryBot.create(:assessment, :for_expired_assignment,
                                     requires_points: true)

      expect(task_point_for(assessment)).to be_valid
    end
  end

  describe "when its submission is deleted" do
    it "keeps the points and drops the link to the submission" do
      task_point = FactoryBot.create(:assessment_task_point, :with_submission)

      task_point.submission.destroy!

      expect(task_point.reload.submission_id).to be_nil
      expect(task_point.points).to be_present
    end
  end
end
