# One entry in the related media list of the tag page.
#
# An entry is either a medium tagged with the tag, or a reference (`item`)
# into a manuscript whose description matches the tag. A reference links to
# the exact position in the manuscript.
class TagMediumComponent < ViewComponent::Base
  ICONS = {
    "LessonMaterial" => "bi-camera-video",
    "WorkedExample" => "bi-lightbulb",
    "Quiz" => "bi-joystick",
    "Repetition" => "bi-arrow-repeat",
    "Exercise" => "bi-pencil-square",
    "Script" => "bi-journal-text",
    "Miscellaneous" => "bi-collection",
    "RandomQuiz" => "bi-shuffle"
  }.freeze
  DEFAULT_ICON = "bi-file-earmark".freeze

  # An action button next to the entry, e.g. "play video"
  Action = Struct.new(:url, :icon, :label)

  def initialize(medium:, item: nil)
    super()
    @medium = medium
    @item = item
  end

  attr_reader :medium

  def reference?
    @item.present?
  end

  def title
    return @item.short_reference.presence || Medium.sort_localized[medium.sort] if reference?

    medium.caption.presence || medium.card_header
  end

  def subtitle
    return medium.card_header if reference? || medium.caption.present?

    nil
  end

  def primary_link
    reference? ? @item.manuscript_link : helpers.medium_path(medium)
  end

  def icon
    ICONS.fetch(medium.sort, DEFAULT_ICON)
  end

  def sort_class
    "tag-media-icon--#{medium.sort.underscore}"
  end

  def actions
    if reference?
      return [Action.new(@item.manuscript_link, "bi-box-arrow-up-right",
                         t("tag_explorer.open_reference"))]
    end

    medium_actions
  end

  private

    def medium_actions
      actions = []
      if medium.video.present?
        actions << Action.new(helpers.play_medium_path(medium), "bi-play-fill",
                              t("tag_explorer.play_video"))
      end
      if medium.manuscript.present?
        actions << Action.new(helpers.display_medium_path(medium), "bi-file-earmark-text",
                              t("tag_explorer.open_manuscript"))
      end
      if medium.sort == "Quiz" && medium.quiz_graph
        actions << Action.new(helpers.take_quiz_path(medium), "bi-joystick",
                              t("tag_explorer.take_quiz"))
      end
      actions
    end
end
