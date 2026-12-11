# How an achievement is named to the student it is about, and how a value
# recorded for it reads. Shared by the exam-admission block and the list of the
# achievements the rule does not ask for, so that one achievement does not get
# two names when it moves from the one to the other.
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
