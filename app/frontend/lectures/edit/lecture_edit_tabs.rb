# The tabs of a lecture's edit page (lectures/edit/edit), by the names that
# edit_lecture_path(lecture, tab:) takes. The command palette reuses them.
module LectureEditTabs
  Tab = Data.define(:name, :label_key)

  ALL = [
    Tab.new("content", "content"),
    Tab.new("home", "admin.lecture.home_tab"),
    Tab.new("settings", "basics.preferences"),
    Tab.new("people", "basics.personnel"),
    Tab.new("groups", "roster.tabs.groups"),
    Tab.new("participants", "basics.participants"),
    Tab.new("orga", "admin.lecture.orga"),
    Tab.new("communication", "admin.lecture.communication"),
    Tab.new("assessments", "assessment.assessments"),
    Tab.new("exams", "assessment.exams")
  ].freeze

  # A legacy seminar manages its tutorials on the people tab and has no
  # groups and participants tabs.
  def self.for(lecture)
    return ALL unless lecture.legacy_seminar

    ALL.reject { |tab| ["groups", "participants"].include?(tab.name) }
  end

  def self.label_key(name)
    ALL.find { |tab| tab.name == name }.label_key
  end
end
