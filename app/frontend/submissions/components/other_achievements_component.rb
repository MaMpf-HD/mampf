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
    key = standing.required_achievements.any? ? "heading_other" : "heading"
    t("submission.hub.achievements.#{key}")
  end

  def achievement_standing(achievement)
    case standing.achievement_status(achievement)
    when :met then t("submission.hub.achievements.done")
    when :ungraded, :unknown then t("submission.hub.standing.not_recorded")
    else recorded_or_not_done(achievement)
    end
  end

  private

    def recorded_or_not_done(achievement)
      value = standing.achievement_value(achievement)
      return t("submission.hub.achievements.not_done") if achievement.boolean? ||
                                                          value.blank?

      recorded_value(achievement, value)
    end
end
