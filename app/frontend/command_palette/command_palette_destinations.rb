# The staff pages of a lecture one can jump to from the command palette: the
# tabs of its edit page and the pages linked from there. The pages of its
# sidebar come from LecturePages.
module CommandPaletteDestinations
  Destination = Data.define(:key, :icon, :label_key, :condition, :path) do
    def offered_for?(lecture)
      condition.call(lecture)
    end
  end

  ROUTES = Rails.application.routes.url_helpers

  # A tab of the lecture's edit page. It is labeled like the tab, unless
  # you set `label_key` to a custom value.
  def self.edit_tab(key, icon, tab, label_key: LectureEditTabs.label_key(tab))
    Destination.new(
      key: key, icon: icon, label_key: label_key,
      condition: lambda { |lecture|
        LectureEditTabs.for(lecture).map(&:name).include?(tab)
      },
      path: ->(lecture) { ROUTES.edit_lecture_path(lecture, tab: tab) }
    )
  end

  # A sub-tab of the assessments tab, shown only if the lecture offers it.
  def self.assessment_sub_tab(key, icon, sub_tab)
    Destination.new(
      key: key, icon: icon,
      label_key: "command_palette.destinations.#{key}.label",
      condition: lambda { |lecture|
        LectureEditTabs.for(lecture).map(&:name).include?("assessments") &&
          AssessmentsOverviewComponent.new(lecture: lecture)
                                      .visible_tabs.include?(sub_tab)
      },
      path: lambda { |lecture|
        ROUTES.edit_lecture_path(lecture, tab: "assessments",
                                          assessment_tab: sub_tab.to_s)
      }
    )
  end

  ALL = [
    edit_tab("edit_content", "bi-pencil-square", "content",
             label_key: "command_palette.destinations.edit_content.label"),
    edit_tab("edit_home", "bi-house-gear", "home",
             label_key: "command_palette.destinations.edit_home.label"),
    edit_tab("settings", "bi-gear", "settings"),
    edit_tab("people", "bi-person-badge", "people"),
    edit_tab("groups", "bi-diagram-3", "groups"),
    edit_tab("participants", "bi-person-lines-fill", "participants"),
    edit_tab("orga", "bi-calendar-event", "orga"),
    edit_tab("communication", "bi-envelope", "communication"),
    edit_tab("assessments", "bi-clipboard-data", "assessments"),
    edit_tab("exams", "bi-journal-check", "exams"),
    assessment_sub_tab("performance", "bi-graph-up", :performance),
    assessment_sub_tab("certifications", "bi-patch-check", :certifications)
  ].freeze
end
