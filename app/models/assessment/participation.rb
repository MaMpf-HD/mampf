module Assessment
  # One student's row in a gradebook: whether they turned up, what they scored
  # and what they were given for it.
  class Participation < ApplicationRecord
    belongs_to :assessment, class_name: "Assessment::Assessment",
                            inverse_of: :assessment_participations
    belongs_to :user
    belongs_to :tutorial, optional: true
    belongs_to :grader, class_name: "User", optional: true, inverse_of: false
    # The scheme that gave the grade, nil for one entered by hand; re-applying
    # a scheme may overwrite the first and must leave the second.
    belongs_to :grade_scheme, class_name: "Assessment::GradeScheme", optional: true,
                              inverse_of: false

    has_many :task_points, dependent: :destroy,
                           class_name: "Assessment::TaskPoint",
                           foreign_key: :assessment_participation_id,
                           inverse_of: :assessment_participation

    enum :status, {
      pending: 0,
      reviewed: 1,
      absent: 2,
      exempt: 3
    }

    scope :submitted, -> { where.not(submitted_at: nil) }
    scope :with_result, -> { where.not(status: :pending) }
    # The rows Assessment#grading_data_for? calls graded, as one query.
    scope :with_grading_data, lambda {
      where.not(status: :pending)
           .or(where.not(points_total: nil))
           .or(where.not(grade_numeric: nil))
           .or(where.not(grade_text: [nil, ""]))
           .or(where(id: TaskPoint.select(:assessment_participation_id)))
    }
    # Rows with a result, a hand-in, points or a grade text (the opposite of
    # ParticipationIndex.blank?). Task points set back to nil don't count.
    scope :with_recorded_work, lambda {
      where.not(status: :pending)
           .or(where.not(submitted_at: nil))
           .or(where(id: TaskPoint.where.not(points: nil).select(:assessment_participation_id)))
           .or(where.not(grade_text: [nil, ""]))
    }

    # The rows Assessment#marked? calls marked, as one query.
    scope :marked, lambda {
      where.not(status: :pending)
           .or(where.not(grade_numeric: nil))
           .or(where.not(grade_text: [nil, ""]))
           .or(where(id: TaskPoint.where.not(points: nil).select(:assessment_participation_id)))
    }

    after_commit :recompute_performance_record,
                 if: :should_recompute_performance_record?

    validates :user_id, uniqueness: { scope: :assessment_id }
    validate :grading_lifecycle_must_be_open
    validates :grade_numeric,
              inclusion: {
                in: [1.0, 1.3, 1.7, 2.0, 2.3, 2.7, 3.0, 3.3, 3.7, 4.0, 5.0],
                allow_nil: true
              }
    validate :assessment_must_be_gradable, if: -> { grade_numeric.present? }
    validate :absence_only_without_hand_in,
             if: -> { (absent? || exempt?) && status_changed? }

    # A student's published exam and talk results in a lecture that they
    # have not closed yet: the lecture home shows them up top, the
    # dashboard points to them.
    def self.new_results_for(user, lecture)
      with_result.joins(:assessment)
                 .preload(:task_points, assessment: [:tasks, :assessable])
                 .where(user: user, result_seen_at: nil)
                 .where(assessment_assessments: { lecture_id: lecture.id,
                                                  assessable_type: ["Exam", "Talk"] })
                 .where.not(assessment_assessments: { results_published_at: nil })
    end

    def self.tutorial_for(user, lecture)
      TutorialMembership.joins(:tutorial)
                        .where(tutorials: { lecture_id: lecture.id },
                               user_id: user.id)
                        .pick(:tutorial_id)
    end

    # A grade entered or applied before the points were corrected may no
    # longer fit them; a scheme's grade is re-applied on request, a grade
    # entered by hand needs somebody to look.
    def points_changed_after_grading?
      return false if graded_at.nil?

      latest = task_points.map(&:updated_at).max
      latest.present? && latest > graded_at
    end

    def display_status
      if pending? && submitted_at.nil?
        assessment.status_without_hand_in
      elsif pending?
        :pending_grading
      else
        status.to_sym
      end
    end

    def recompute_points_total!
      update!(points_total: task_points.sum(:points))
    end

    # Refresh graded_at even when already reviewed: SubmissionsHub::Sheet
    # uses it to show newly entered points since the user's last seen_at.
    # A row that carries a grade keeps it and the time it was given; points
    # corrected afterwards are the grading table's to point out.
    def update_status_if_all_scored!(grader: nil)
      return if absent? || exempt? || grade_numeric.present?
      return if assessment.tasks.none?

      unless all_tasks_scored?
        update!(status: :pending, graded_at: nil, grader: nil) if reviewed?
        return
      end

      update!(status: :reviewed, graded_at: Time.current,
              grader: grader || self.grader)
    end

    # False without tasks: nothing scored is not everything scored. A table
    # asks this per row with the associations already loaded.
    def all_tasks_scored?
      tasks = assessment.tasks
      task_ids = tasks.loaded? ? tasks.map(&:id) : tasks.pluck(:id)
      return false if task_ids.empty?

      points_by_task_id = if task_points.loaded?
        task_points.to_h { |point| [point.task_id, point.points] }
      else
        task_points.pluck(:task_id, :points).to_h
      end
      task_ids.none? { |task_id| points_by_task_id[task_id].nil? }
    end

    # The one place the student side asks whether a sheet's marks may be
    # shown. Sheets have no release step - what a tutor saves, the student
    # sees - so the answer today is "somebody wrote a value on some task".
    # Everything student facing about sheets reads it here, so should sheets
    # ever get a release step, this is the single line that changes.
    #
    # Deliberately not `points_total`: a row saved with every field left blank
    # creates task points of nil, and the sum `Assessment::TaskPoint` writes
    # back arrives as 0, not nil - "nothing entered" would read as "zero".
    def results_visible?
      return task_points.any? { |point| !point.points.nil? } if task_points.loaded?

      task_points.where.not(points: nil).exists?
    end

    # Whether the student may see this row's result on the lecture home:
    # the results are published and the row carries one. Exams and talks have
    # this release step; results_visible? only asks whether points were entered,
    # which is all a sheet waits for.
    def result_released?
      assessment.results_published? && !pending?
    end

    private

      # Nothing may be marked before the assessable says grading is open. Leaving
      # `pending` counts as marking even when no grade is written with it, which
      # is why the status is checked separately from the attribute list.
      def grading_lifecycle_must_be_open
        return if assessment&.grading_open?

        grading_attributes = changes.keys & ["grade_numeric", "grade_text",
                                             "points_total", "grader_id", "graded_at"]
        becoming_reviewed = status_changed?(to: "reviewed")

        # An excuse handed in after the window closed still has to take the
        # no-show grade with it, and clearing is not grading.
        return if status_changed?(to: "exempt") &&
                  grading_attributes.all? { |attribute| self[attribute].nil? }

        return unless grading_attributes.any? || becoming_reviewed

        errors.add(:base, :early_grading_not_allowed)
      end

      def assessment_must_be_gradable
        return unless assessment&.assessable
        return if assessment.assessable.is_a?(::Assessment::Gradable)

        errors.add(:grade_numeric, :not_gradable)
      end

      # submitted_at also records paper submissions, so absence cannot depend
      # only on a Submission. Rejected submissions may still be exempted with
      # a certificate.
      def absence_only_without_hand_in
        return unless assessment&.assessable.is_a?(Assignment)
        return unless handed_in? || results_visible?

        errors.add(:status, :handed_in)
      end

      # A team formed with its code but without a file has handed nothing in.
      def handed_in?
        submitted_at_was.present? ||
          Submission.with_uploads.joins(:user_submission_joins)
                    .where(assignment_id: assessment.assessable_id,
                           user_submission_joins: { user_id: user_id })
                    .exists?(accepted: [nil, true])
      end

      def should_recompute_performance_record?
        achievement_grade_text_changed? || saved_change_to_status?
      end

      def achievement_grade_text_changed?
        saved_change_to_grade_text? &&
          assessment&.assessable_type == "Achievement"
      end

      def recompute_performance_record
        lecture = assessment&.lecture
        return unless lecture

        StudentPerformance::ComputationService
          .new(lecture: lecture)
          .compute_and_upsert_record_for(user)
      end
  end
end
