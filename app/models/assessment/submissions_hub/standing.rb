module Assessment
  module SubmissionsHub
    # What the exam-admission block reads. The record carries achievements as two
    # id lists, met and not graded yet, and never the value behind one - so
    # "you have 67.3 %" comes alongside rather than out of it.
    #
    # With `tests_apart` the points are the homework's alone and the two
    # `test_points_*` figures hold the tests'.
    #
    # `pass_fail_tests` counts the tests with a passing threshold, `tests_passed`
    # and `tests_failed` those of them the student can see a result for, and
    # `tests_excused` those the student was excused from.
    # `past_tests_without_threshold` counts the tests whose week is over and
    # that can be neither passed nor failed.
    #
    # `achievements` includes the required ones.
    Standing = Struct.new(:record, :rule, :achievements, :achievement_values,
                          :points_still_open, :points_marked_so_far,
                          :points_awaiting_marks, :sheets_awaiting_marks,
                          :assignments_complete, :uses_exam_eligibility,
                          :tests_apart, :test_points_total,
                          :test_points_marked_so_far,
                          :pass_fail_tests, :tests_passed, :tests_failed,
                          :tests_excused, :past_tests_without_threshold,
                          keyword_init: true) do
      def conditions?
        uses_exam_eligibility && rule.present?
      end

      def required_achievements
        rule ? rule.required_achievements.to_a : []
      end

      # All achievements that StandingComponent does not list as conditions.
      def other_achievements
        return achievements.to_a unless conditions?

        required_ids = required_achievements.map(&:id)
        achievements.to_a.reject { |achievement| achievement.id.in?(required_ids) }
      end

      # Not in either list means the lecture graded it and the value fell short.
      def achievement_status(achievement)
        return :unknown unless record
        return :met if achievement.id.in?(record.achievements_met_ids)
        return :ungraded if achievement.id.in?(record.achievements_ungraded_ids)

        :not_met
      end

      def achievement_value(achievement)
        achievement_values[achievement.id]
      end

      def points_total
        record&.points_total_materialized
      end

      def tests_settled
        tests_passed.to_i + tests_failed.to_i
      end

      def tests_to_come
        pass_fail_tests.to_i - tests_settled - tests_excused.to_i
      end

      def tests_needed
        rule&.min_tests_passed
      end

      def tests_out_of_reach?
        tests_short? && !excused_tests_decide?
      end

      # Too few tests are passed, but only because of the excused ones.
      def tests_up_to_lecturer?
        tests_short? && excused_tests_decide?
      end

      def tests_short?
        return false unless assignments_complete && tests_needed

        tests_passed.to_i + tests_to_come < tests_needed
      end

      def excused_tests_decide?
        tests_passed.to_i + tests_to_come + tests_excused.to_i >= tests_needed
      end

      # Two maxima live here, and they answer different questions.
      # `points_marked_so_far` is what the reader has been weighed against and
      # is what the block shows; `points_max_at_end` is everything the term
      # will hold and is only ever used to ask whether a threshold can still be
      # reached. They are never to be put over one another.
      def points_max_at_end
        record&.points_max_materialized
      end

      # Not `record.percentage_materialized`: that one is taken of every sheet
      # the lecture has set up, the one still running included, so it measures
      # how far the term has got rather than how the reader is doing.
      def percentage
        return unless points_total && points_marked_so_far.to_f.positive?

        (points_total / points_marked_so_far * 100).round(2)
      end

      # What the rule asks of what has been marked - the mark on the bar.
      def required_points_so_far
        rule&.required_points(points_marked_so_far)
      end

      # What it will ask once every sheet is in - the only threshold a
      # reachability claim may be measured against.
      def required_points_at_end
        rule&.required_points(points_max_at_end)
      end

      # The best this student could still reach: what is marked plus everything
      # that is not decided yet - which includes sheets nobody has handed in.
      # Below the threshold, nothing they do now changes the outcome, and that
      # is the only place the block says so in red.
      def reachable_points
        return unless points_total

        points_total + (points_still_open || 0)
      end

      # Only once the lecture says its sheets are all in. Another sheet lifts
      # what is reachable by its points and the threshold by half of them, so
      # while the list is still growing "out of reach" can turn back into
      # "reachable" - and this sentence is the one place the block passes
      # judgement rather than describing.
      def points_out_of_reach?
        return false unless assignments_complete

        needed = required_points_at_end
        return false unless needed && reachable_points

        reachable_points < needed
      end
    end
  end
end
