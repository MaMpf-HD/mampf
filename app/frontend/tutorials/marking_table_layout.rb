# Defines the columns, pins, and widths shared by table headers and rows.
class MarkingTableLayout
  class UnsupportedAssessableError < StandardError; end

  WIDTHS = {
    team: 200,
    tutorial: 120,
    status: 170,
    status_compact: 50,
    task: 90,
    total: 100,
    passed: 150,
    talk: 200,
    grade: 110,
    note: 180,
    graded: 220,
    save: 90,
    hand_in: 140,
    correction: 140,
    value: 150
  }.freeze

  # Pin :talk and :team so the talk and speaker remain visible while
  # scrolling through the grade and note columns. An exam has two tables,
  # one for the points and one for the grade; `table_option` picks.
  def self.for(assessable:, grading_scope: nil, table_option: :points)
    case assessable
    when Assignment
      columns = [:team]
      columns << :tutorial if grading_scope.is_a?(Lecture)
      if assessable.assessable?
        columns += [:status, :tasks, :total]
        columns << :passed if assessable.passing_points
        columns << :save
      end
      columns += [:hand_in, :correction] unless assessable.kind_test?
      # Up to four buttons stand beside a team's names here: hand over, put
      # on, take off and email. A test's row holds four in the save column
      # as well: absence, exemption, save and reload.
      widths = { team: 240 }
      widths[:save] = 170 if assessable.kind_test?
      new(columns: columns, body: :tasks, widths: widths)
    when Talk
      new(columns: [:talk, :team, :status, :grade, :note, :graded, :save],
          body: :single_grade, left: [:talk, :team])
    when Exam
      if table_option == :grading
        new(columns: [:team, :status_compact, :total, :grade, :save], body: :single_grade)
      else
        new(columns: [:team, :status, :tasks, :total, :save], body: :tasks)
      end
    when Achievement
      columns = [:team]
      columns << :tutorial if grading_scope.is_a?(Lecture)
      # Three buttons stand in the save column here: excuse, save, reload.
      new(columns: columns + [:status, :value, :save], body: :achievement,
          widths: { save: 130 })
    else
      raise(UnsupportedAssessableError, "No marking table layout for #{assessable.class}")
    end
  end

  attr_reader :columns, :body, :left, :right

  def initialize(columns:, body:, left: [:team], right: [:save], widths: {})
    @columns = columns
    @body = body
    @left = left
    @right = right
    @widths = WIDTHS.merge(widths)
  end

  def show?(column)
    columns.include?(column)
  end

  def pinned?(column)
    left.include?(column) || right.include?(column)
  end

  def column_class(column)
    raise(ArgumentError, "Unknown marking table column #{column}") unless @widths.key?(column)

    css = "#{column.to_s.dasherize}-col"
    pinned?(column) ? "sticky-col #{css}" : css
  end

  def offsets
    left_offsets = left.each_with_index.to_h { |column, i| [column, width_of(left[0, i])] }
    right_offsets = right.reverse.each_with_index.to_h do |column, i|
      [column, width_of(right.reverse[0, i])]
    end
    left_offsets.merge(right_offsets)
  end

  def css_vars
    vars = @widths.map { |column, width| "--#{column.to_s.dasherize}-width:#{width}px" }
    vars += left.map { |column| "--#{column.to_s.dasherize}-left:#{offsets[column]}px" }
    vars += right.map { |column| "--#{column.to_s.dasherize}-right:#{offsets[column]}px" }
    vars += ["--sticky-left-width:#{width_of(left)}px",
             "--sticky-right-width:#{width_of(right)}px"]
    vars.join(";")
  end

  private

    def width_of(columns)
      columns.sum { |column| @widths.fetch(column) }
    end
end
