# The staff pages of a lecture one can jump to from the command palette: the
# tabs of its edit page and the pages linked from there. The pages of its
# sidebar come from LecturePages.
module CommandPaletteDestinations
  Destination = Data.define(:key, :icon, :condition, :path) do
    def offered_for?(lecture)
      condition.call(lecture)
    end
  end

  ROUTES = Rails.application.routes.url_helpers

  # A tab of the lecture's edit page (`params` select the sub-tab).
  def self.edit_tab(key, icon, tab, params: {}, condition: ->(_lecture) { true })
    Destination.new(
      key: key, icon: icon,
      condition: lambda { |lecture|
        LectureEditTabs.for(lecture).include?(tab) && condition.call(lecture)
      },
      path: ->(lecture) { ROUTES.edit_lecture_path(lecture, tab: tab, **params) }
    )
  end

  # Whether the assessments tab of a lecture shows the given sub-tab.
  def self.assessment_tab_visible?(sub_tab)
    lambda { |lecture|
      AssessmentsOverviewComponent.new(lecture: lecture).visible_tabs.include?(sub_tab)
    }
  end

  ALL = [
    edit_tab("edit_content", "bi-pencil-square", "content"),
    edit_tab("edit_home", "bi-house-gear", "home"),
    edit_tab("settings", "bi-gear", "settings"),
    edit_tab("people", "bi-person-badge", "people"),
    edit_tab("groups", "bi-diagram-3", "groups"),
    edit_tab("participants", "bi-person-lines-fill", "participants"),
    edit_tab("orga", "bi-calendar-event", "orga"),
    edit_tab("communication", "bi-envelope", "communication"),
    edit_tab("assessments", "bi-clipboard-data", "assessments"),
    edit_tab("exams", "bi-journal-check", "exams"),
    edit_tab("performance", "bi-graph-up", "assessments",
             params: { assessment_tab: "performance" },
             condition: assessment_tab_visible?(:performance)),
    edit_tab("certifications", "bi-patch-check", "assessments",
             params: { assessment_tab: "certifications" },
             condition: assessment_tab_visible?(:certifications))
  ].freeze
end
