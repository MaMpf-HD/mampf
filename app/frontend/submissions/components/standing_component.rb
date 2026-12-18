# The exam-admission block: what the reader has, what the lecture asks, and one
# line per condition in the words the rule was written in. Grey, unframed - it
# is the ground the action card stands on, not a second card.
#
# It is a second place on the page, which is why the actions that move a
# submission answer with a Turbo Stream rather than a frame: what it says is
# read from the same sheets the card is, and the two must not drift apart.
class StandingComponent < ViewComponent::Base
  include ActiveSupport::NumberHelper

  # Named here rather than spelled out at each end: a stream target that stops
  # matching updates nothing and reports nothing.
  TARGET = "exam_standing".freeze

  attr_reader :standing, :compact

  delegate :rule, :record, :points_total, :points_marked_so_far,
           :points_awaiting_marks,
           :sheets_awaiting_marks, :percentage, :required_points_so_far,
           :required_points_at_end, :reachable_points, :points_out_of_reach?,
           :required_achievements, :tests_apart, :test_points_total,
           :test_points_marked_so_far, :tests_passed, :tests_settled,
           :tests_to_come, :tests_needed, :tests_out_of_reach?, :tests_up_to_lecturer?,
           :tests_excused, to: :standing

  def initialize(standing:, compact: false)
    super()
    @standing = standing
    @compact = compact
  end

  def target
    TARGET
  end

  def marked?
    points_total.present?
  end

  # An absolute rule names a number rather than a share, and the whole block
  # reads differently for it: its own target is the base, and the bar's end is
  # the threshold.
  def absolute?
    rule&.threshold_mode_absolute? && rule.min_points_absolute.to_f.positive?
  end

  # The base has to be said aloud. "34 of 36" on its own reads as a term worth
  # 36 points, when what it means is the two sheets that have come back marked.
  def points_line
    if absolute?
      key = tests_apart ? "of_needed_sheets" : "of_needed"
      return t("submission.hub.standing.#{key}", max: number(rule.min_points_absolute))
    end
    base = points_marked_so_far
    return t("submission.hub.standing.no_max") unless base.to_f.positive?
    return t("submission.hub.standing.of_marked_sheets", max: number(base)) if tests_apart

    t("submission.hub.standing.of_marked", max: number(base))
  end

  def tests_line
    return if compact

    parts = [tests_passed_part, tests_excused_part, test_points_part].compact
    return if parts.empty?

    (parts + [tests_to_come_part].compact).join(" · ")
  end

  def total
    marked? ? number(points_total) : "—"
  end

  # A bar needs a scale, and which scale is the rule's question. A percentage
  # rule weighs the reader against what has been marked, so bar and mark end up
  # the same quantity; an absolute rule weighs them against the number it
  # names. Either way a full bar means the condition is met.
  def bar_max
    absolute? ? rule.min_points_absolute : points_marked_so_far
  end

  def bar?
    bar_max.to_f.positive?
  end

  def earned_percentage
    return 0 unless bar?

    [(points_total.to_f / bar_max * 100).round(2), 100].min
  end

  # The rule's own number, unconverted: both sides of the bar are now shares of
  # the same thing. An absolute rule gets no mark - its threshold is where the
  # bar ends.
  def mark_percentage
    return unless bar? && rule&.threshold_mode_percentage?

    rule.min_percentage.to_f.round(2)
  end

  def mark_label
    t("submission.hub.standing.mark_percentage",
      percentage: number(rule.min_percentage))
  end

  # The points behind the mark, for anybody who can hover. Nothing hangs on it:
  # there is no hovering on a phone.
  def mark_title
    return unless mark_percentage

    t("submission.hub.standing.needed", points: number(required_points_so_far))
  end

  def bar_reader_label
    if absolute?
      return t("submission.hub.standing.bar_absolute",
               points: number(points_total),
               needed: number(rule.min_points_absolute))
    end
    unless mark_percentage
      return t("submission.hub.standing.bar_plain",
               percentage: earned_percentage)
    end

    t("submission.hub.standing.bar_with_mark", percentage: earned_percentage,
                                               required: number(mark_percentage))
  end

  # The line above names its base - "of 10 points possible so far" - so this one
  # only has to say what is outstanding and that it is not in there. Naming a
  # second number here would put two maxima next to each other and leave the
  # reader to work out which of them they are being measured against.
  # The compact form on the lecture home leaves out what is still with the
  # tutor and links to the hand-ins page for it instead.
  def aside_line
    return pending_line unless compact

    pending_line unless marked?
  end

  def pending_line
    return t("submission.hub.standing.nothing_marked") unless marked?
    return unless points_awaiting_marks.to_f.positive?

    t("submission.hub.standing.awaiting_marks",
      count: sheets_awaiting_marks, points: number(points_awaiting_marks))
  end

  def conditions?
    standing.uses_exam_eligibility && rule.present?
  end

  # What the lecture asks, in its own words. The absolute one names its number
  # alone: putting it over the term's total would bring back the very figure
  # this block stopped measuring by.
  def points_condition
    return unless rule && required_points_at_end

    if rule.threshold_mode_percentage?
      t("submission.hub.standing.condition_percentage",
        percentage: number(rule.min_percentage))
    else
      t("submission.hub.standing.condition_absolute",
        points: number(required_points_at_end))
    end
  end

  # No base, no share: with nothing marked yet there is no percentage to
  # have, and "0 %" would read as a verdict on somebody who has not been
  # measured at all. The table shows a dash for the same record.
  def points_standing
    if rule.threshold_mode_percentage?
      return t("submission.hub.standing.you_have_nothing_marked") if percentage.nil?

      return t("submission.hub.standing.you_have_percent",
               percentage: number(percentage))
    end

    t("submission.hub.standing.you_have_points", points: total)
  end

  def tests_condition
    return unless rule && tests_needed

    t("submission.hub.standing.condition_tests", count: tests_needed)
  end

  def tests_standing
    have = t("submission.hub.standing.you_have_tests",
             passed: tests_passed.to_i, settled: tests_settled)
    return have unless tests_up_to_lecturer?

    "#{have} · #{t("submission.hub.standing.tests_lecturer_decides")}"
  end

  def achievement_label(achievement)
    return achievement.title if achievement.boolean?

    t("submission.hub.standing.achievement_threshold",
      title: achievement.title, threshold: number(achievement.threshold),
      unit: achievement.percentage? ? "%" : "")
      .squish
  end

  # `:unknown` is "there is no record for this reader at all" - a different thing
  # from a condition that was graded and fell short, and it must not be shown as
  # one.
  def achievement_standing(achievement)
    case standing.achievement_status(achievement)
    when :met then t("submission.hub.standing.passed")
    when :ungraded, :unknown then t("submission.hub.standing.not_recorded")
    else recorded_or_failed(achievement)
    end
  end

  # Red appears at most once, and only where nothing can change it any more: one
  # loss is a fact, three is a scolding. The points come first because they are
  # the condition a student can still work on.
  def lost
    @lost ||= if points_out_of_reach?
      :points
    elsif tests_out_of_reach?
      :tests
    else
      failed_achievements.first
    end
  end

  def points_class
    lost == :points ? "req-lost" : "req-settled"
  end

  def tests_class
    lost == :tests ? "req-lost" : "req-settled"
  end

  def achievement_class(achievement)
    lost == achievement ? "req-lost" : "req-settled"
  end

  # Only where something is settled against the reader is there anything to
  # explain; a standing that is merely open explains itself.
  def explanation
    return unless lost

    parts = []
    parts << out_of_reach_sentence if points_out_of_reach?
    parts << tests_out_of_reach_sentence if tests_out_of_reach?
    parts << failed_sentence if failed_achievements.any?
    parts << t("submission.hub.standing.ask_your_tutor")
    parts.join(" ")
  end

  private

    def failed_achievements
      required_achievements.select do |achievement|
        standing.achievement_status(achievement) == :not_met
      end
    end

    def out_of_reach_sentence
      t("submission.hub.standing.out_of_reach",
        best: number(reachable_points), needed: number(required_points_at_end))
    end

    # Names the passing threshold while earlier tests have none, so that the
    # count does not read as one of all the tests in the list below.
    def tests_passed_part
      return unless tests_settled.positive?

      mixed = standing.past_tests_without_threshold.to_i.positive?
      key = mixed ? "tests_with_threshold_passed_so_far" : "tests_passed_so_far"
      t("submission.hub.standing.#{key}",
        passed: tests_passed.to_i, count: tests_settled)
    end

    # Starts with "Tests:" unless the count of passed tests stands before it.
    def test_points_part
      return unless tests_apart

      key = "submission.hub.standing.#{tests_settled.positive? ? "test_points" : "tests_apart"}"
      if test_points_marked_so_far.to_f.positive?
        return t(key, points: number(test_points_total),
                      max: number(test_points_marked_so_far))
      end

      t("#{key}_no_max", points: number(test_points_total)) if test_points_total.to_f.positive?
    end

    def tests_excused_part
      return unless tests_excused.to_i.positive?

      t("submission.hub.standing.tests_excused", count: tests_excused.to_i)
    end

    def tests_to_come_part
      return unless standing.assignments_complete && tests_to_come.positive?

      t("submission.hub.standing.tests_to_come", count: tests_to_come)
    end

    def tests_out_of_reach_sentence
      t("submission.hub.standing.tests_out_of_reach",
        best: tests_passed.to_i + tests_to_come, count: tests_needed)
    end

    def failed_sentence
      t("submission.hub.standing.recorded_as_failed",
        names: failed_achievements.map(&:title).to_sentence)
    end

    # An achievement that carries a number says what was recorded; one that is
    # simply done or not done says that.
    def recorded_or_failed(achievement)
      value = standing.achievement_value(achievement)
      return t("submission.hub.standing.not_passed") if achievement.boolean? ||
                                                        value.blank?

      t("submission.hub.standing.you_have_value", value: value,
                                                  unit: achievement.percentage? ? "%" : "")
        .squish
    end

    def number(value)
      number_to_rounded(value || 0, precision: 2,
                                    strip_insignificant_zeros: true)
    end
end
