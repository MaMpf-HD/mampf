class CommandPaletteComponent < ViewComponent::Base
  GROUPS = [:pinned, :recent, :lectures, :lecture_pages, :go_to].freeze

  def initialize(user:, lecture: nil)
    super()
    @user = user
    @lecture = lecture
  end

  def controller_data
    data = {
      controller: "command-palette",
      command_palette_me_url_value: command_palette_me_path(version: me_version),
      command_palette_catalog_url_value: command_palette_catalog_path,
      command_palette_user_id_value: @user.id,
      command_palette_group_labels_value: group_labels.to_json,
      command_palette_pin_path_value: pin_lecture_path,
      command_palette_unpin_path_value: unpin_lecture_path,
      command_palette_pin_label_value: t("command_palette.pin"),
      command_palette_unpin_label_value: t("command_palette.unpin")
    }
    return data if @lecture.blank?

    data.merge(command_palette_lecture_id_value: @lecture.id)
  end

  private

    # The browser keeps the user's data across Turbo visits, keyed by this URL.
    # Another user, locale or pin (which touches the user) needs fresh data.
    def me_version
      "#{@user.id}-#{I18n.locale}-#{@user.updated_at.to_i}"
    end

    # The ResultGroup names of types.ts mapped to their headings.
    def group_labels
      GROUPS.to_h do |group|
        [group.to_s.camelize(:lower), t("command_palette.groups.#{group}")]
      end
    end
end
