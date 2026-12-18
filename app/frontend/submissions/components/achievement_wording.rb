# Texts for an achievement on the student's submissions page, shared by
# StandingComponent and OtherAchievementsComponent.
module AchievementWording
  include ActiveSupport::NumberHelper

  def achievement_label(achievement)
    return achievement.title if achievement.boolean?

    t("submission.hub.standing.achievement_threshold",
      title: achievement.title,
      threshold: number_to_rounded(achievement.threshold, precision: 2,
                                                          strip_insignificant_zeros: true),
      unit: achievement_unit(achievement))
      .squish
  end

  def recorded_value(achievement, value)
    t("submission.hub.standing.you_have_value",
      value: value, unit: achievement_unit(achievement))
      .squish
  end

  private

    def achievement_unit(achievement)
      achievement.percentage? ? "%" : ""
    end
end
