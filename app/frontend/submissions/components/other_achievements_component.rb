# Lists the achievements that are no conditions for exam admission. They read
# "done" and "not done" instead of "passed" and "not passed".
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

    def recorded_or_done(achievement)
      value = standing.achievement_value(achievement)
      return recorded_value(achievement, value) unless achievement.boolean? ||
                                                       value.blank?

      met = standing.achievement_status(achievement) == :met
      t("submission.hub.achievements.#{met ? "done" : "not_done"}")
    end
end
