# Toolbar above the neighbourhood graph on the tag page: switches between the
# tags of the user's lectures and all tags.
#
# Each option is a link that only reloads the tag explorer (Turbo Frame), but
# still updates the URL such that the current view can be shared and the
# browser history works.
class TagGraphToolbarComponent < ViewComponent::Base
  FRAME_ID = "tag_explorer".freeze
  SCOPES = ["mine", "all"].freeze

  def initialize(tag:, scope:)
    super()
    @explored_tag = tag
    @scope = scope
  end

  def scope_options
    SCOPES.map do |scope|
      active = scope == @scope
      link_to(t("tag_explorer.scope_#{scope}"),
              helpers.tag_path(@explored_tag, scope: scope),
              class: class_names("tag-segment-option", active: active),
              title: t("tag_explorer.scope_#{scope}_hint"),
              aria: { current: (active ? "true" : nil) },
              data: { turbo_frame: FRAME_ID, turbo_action: "advance" })
    end
  end
end
