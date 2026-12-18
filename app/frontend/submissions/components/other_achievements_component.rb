# The achievements the exam-admission rule does not ask for, below the
# exam-admission block. While a lecture has no rule yet - many write theirs near
# the end of term - that is all of them, and without this list a ticked
# blackboard talk would be visible to the tutor only.
#
# None of them is a condition, so nothing here is said as a verdict: "done"
# rather than "passed", and no red.
class OtherAchievementsComponent < ViewComponent::Base
  include AchievementWording

  attr_reader :standing

  def initialize(standing:)
    super()
    @standing = standing
  end

  def render?
    achievements.any?
  end

  def achievements
    @achievements ||= standing.other_achievements
  end

  # "Other" only once there are required achievements above to be other than.
  def heading
    above = standing.conditions? && standing.required_achievements.any?
    t("submission.hub.achievements.#{above ? "heading_other" : "heading"}")
  end

  def achievement_standing(achievement)
    case standing.achievement_status(achievement)
    when :ungraded, :unknown then t("submission.hub.standing.not_recorded")
    else recorded_or_done(achievement)
    end
  end

  private

    # A number reads as what was recorded, whether it reaches the threshold or
    # not; only an achievement without one says done or not done.
    def recorded_or_done(achievement)
      value = standing.achievement_value(achievement)
      return recorded_value(achievement, value) unless achievement.boolean? ||
                                                       value.blank?

      met = standing.achievement_status(achievement) == :met
      t("submission.hub.achievements.#{met ? "done" : "not_done"}")
    end
end
