module Assessment
  module SubmissionsHub
    # One row of the sheet list. The state table lives here rather than on a
    # model because a row's state is the assignment, the participation and the
    # submission read together, and no one of the three knows the other two.
    Sheet = Struct.new(:assignment, :assessment, :participation, :submission,
                       :tasks, :points_by_task_id, :user, :sighting,
                       keyword_init: true) do
      # The first line that applies wins, and the order is the whole content of
      # this method. Entered points come before everything below them: sheets
      # have no release step, so a value a tutor wrote shows as soon as it is
      # there, and it must not disappear again while the rest of the sheet is
      # being typed - which is what asking `reviewed?` first would do, because
      # emptying one field puts the participation back to pending.
      # Below the marks the deadline decides: while the sheet is open a hand-in
      # reads "Handed in", and only once it is closed does it start waiting.
      def state
        return :no_points unless assessment&.requires_points
        return :exempt if participation&.exempt?
        return :absent if participation&.absent?
        return :marked if results_visible? && participation.reviewed?
        return :partially_marked if results_visible?
        return :awaiting_marks if participation&.reviewed?
        return :rejected if submission&.accepted == false
        return closed_state if assignment.totally_expired?

        open_state
      end

      # A sheet that closed without the reader on any team: the team may still
      # take them in with its code, until it has been marked - which is asked
      # when the code arrives.
      def joinable_late?
        state == :missed && assessment&.requires_submission
      end

      # The team's side of a late join: its code, while the reader's own row is
      # still unmarked. Whether a partner's row is, is asked when the code arrives.
      def late_join_code
        return unless state == :awaiting_marks && !participation.reviewed?
        return unless assessment.requires_submission

        submission&.token
      end

      # Whatever the participation carries is shown. The 0 the other states read
      # is not carried by anything - it is the statement "this sheet counts and
      # counts as nothing", and that takes something having been at stake.
      def points
        case state
        when :marked, :partially_marked then participation&.points_total
        when :absent, :missed, :not_recorded, :rejected
          BigDecimal("0") if scale?
        end
      end

      def max_points
        assessment&.effective_total_points
      end

      # The verdict as far as the student can see it: nil before the result
      # is visible, for homework and for a test without a passing threshold.
      def test_verdict
        return unless state.in?([:marked, :absent, :exempt])

        assignment.test_verdict(status: participation.status,
                                points_total: participation.points_total)
      end

      # Every assignment gets its assessment the moment it is created and its
      # problems whenever the lecturer gets round to them, so a sheet with no
      # problems on it is not a rare sheet - it is every sheet, for a while.
      # This is what the fold explains when it has no numbers to show.
      def tasks_set_up?
        tasks.any?
      end

      # Whether there is anything to measure against - what a denominator and a
      # bar need, and a different question from the one above: a task may be
      # worth 0 and `Assessment::TaskPoint` puts no ceiling on what a tutor may
      # award, so a sheet can carry points with no scale to read them on.
      def scale?
        max_points.to_f.positive?
      end

      def results_visible?
        participation&.results_visible? || false
      end

      def task_points
        points_by_task_id.values
      end

      def points_for(task)
        points_by_task_id[task.id]&.points
      end

      # A participation may carry no stamp of its own; the task points always
      # carry when they were written, so they answer where it does not.
      def marked_at
        return unless participation

        participation.graded_at || latest_task_point&.updated_at
      end

      # Who entered the points. The participation names them once every
      # problem is marked; a half-marked sheet has nobody yet.
      def grader
        participation&.grader
      end

      def correction_visible?
        submission&.correction.present? || state.in?([:marked, :partially_marked])
      end

      def new_correction?
        newer_than?(submission&.corrected_at, sighting&.seen_at)
      end

      # Participation#update_status_if_all_scored! refreshes graded_at on each
      # complete point entry, so editing reviewed points makes them new again.
      def new_points?
        return false unless state == :marked

        newer_than?(participation.graded_at, sighting&.seen_at)
      end

      def news?
        new_correction? || new_points?
      end

      def team
        submission ? submission.users.to_a : []
      end

      def partners
        team - [user]
      end

      private

        def newer_than?(happened_at, seen_at)
          return false unless happened_at

          seen_at.nil? || seen_at < happened_at
        end

        def latest_task_point
          task_points.select(&:updated_at).max_by(&:updated_at)
        end

        # A file without a `submitted_at` costs points without anybody having done
        # anything wrong, which is why it has a state of its own. A sheet that
        # comes in on paper is with the tutor until they record it, so nothing
        # is missing yet. Missing test points do not prove absence either;
        # tutors record it, and an unrecorded test stays open like the sheet.
        def closed_state
          return :awaiting_record if assignment.kind_test? && participation&.submitted_at.nil?

          if participation&.submitted_at
            return submission&.correction.present? ? :correction_uploaded : :awaiting_marks
          end
          return :not_recorded if submission&.manuscript.present?

          assessment.requires_submission ? :missed : :awaiting_record
        end

        # A sheet that is not handed in through MaMpf has nothing to say about
        # files or the grace period while it is open; what it says is the
        # deadline.
        #
        # The grace period is for those who have not handed in yet: a file that
        # arrived in time is handed in, whatever the clock says now.
        def open_state
          return :hand_in_elsewhere unless assessment.requires_submission
          return :tutor_decides if submission&.too_late? && submission.accepted.nil?
          return :handed_in if submission&.manuscript.present?

          assignment.in_grace_period? ? :grace_period : :nothing_handed_in
        end
    end
  end
end
