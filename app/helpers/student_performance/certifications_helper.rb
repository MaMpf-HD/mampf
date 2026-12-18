module StudentPerformance
  module CertificationsHelper
    # What the sweep would decide, asked back before it runs. Joined in Ruby:
    # a comma of its own in the markup renders with a space in front of it.
    def bulk_accept_confirmation(passed:, failed:, inconclusive:)
      scope = "student_performance.certifications.index"
      forecast = ["#{passed} #{t("#{scope}.proposed_passed")}",
                  "#{failed} #{t("#{scope}.proposed_failed")}"]
      forecast << "#{inconclusive} #{t("#{scope}.proposed_inconclusive")}" if inconclusive.positive?
      t("#{scope}.bulk_accept_confirm", forecast: forecast.join(", "))
    end

    # The row's buttons look like the marking tables' rows' do.
    def row_action_classes
      ParticipationRowComponent::ROW_ACTION_CLASSES
    end

    # Whether the open list of sheets and tests defers every proposal. It does
    # for a rule that asks for points or for passed tests.
    def assignment_list_holds_back?(lecture, rule)
      rule.present? && rule.depends_on_assignments? &&
        !lecture.assignments_complete?
    end

    # The reasons a row spells out. While the open list of sheets defers every
    # proposal, they all defer for the same reason, and the box above the
    # table gives it once, so the rows stay empty.
    def proposal_reasons(proposal)
      case proposal.proposed_status
      when :failed
        proposal.missed_criteria.map do |criterion|
          t("student_performance.evaluator.missed.#{criterion}")
        end
      when :inconclusive
        return [] if proposal.details[:assignments_incomplete]

        proposal.verdict_deferral_reasons.map do |reason|
          deferral_text(proposal, reason)
        end
      else
        []
      end
    end

    # Two of the reasons can say how many sheets they are about, and a reader
    # deciding on somebody needs that: "not due yet" covers anything between
    # one sheet and the rest of the term.
    def deferral_text(proposal, reason)
      case reason
      when :points_not_due
        not_due_text(proposal.details[:not_due_sheets], proposal.details[:not_due_tests])
      when :points_pending
        deferral_count(reason, proposal.details[:pending_sheets])
      when :tests_open
        t("student_performance.evaluator.deferral.tests_open",
          passed: proposal.details[:tests_passed],
          open: proposal.details[:tests_still_open])
      when :tests_excused
        t("student_performance.evaluator.deferral.tests_excused",
          passed: proposal.details[:tests_passed],
          excused: proposal.details[:tests_excused_count])
      else
        t("student_performance.evaluator.deferral.#{reason}")
      end
    end

    # Dropping a pass is the one reset with a consequence outside this page.
    def reset_confirmation(certification)
      text = t("student_performance.certifications.index.reset_confirm")
      return text unless certification.passed?

      "#{text} #{t("student_performance.certifications.index.reset_confirm_passed")}"
    end

    private

      def deferral_count(reason, sheets)
        t("student_performance.evaluator.deferral.#{reason}", count: sheets.to_i)
      end

      def not_due_text(sheets, tests)
        parts = []
        if sheets.to_i.positive?
          parts << t("student_performance.evaluator.deferral.sheet_count", count: sheets)
        end
        if tests.to_i.positive?
          parts << t("student_performance.evaluator.deferral.test_count", count: tests)
        end
        t("student_performance.evaluator.deferral.points_not_due", what: parts.to_sentence)
      end
  end
end
