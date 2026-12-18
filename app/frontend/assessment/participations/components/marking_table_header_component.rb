class MarkingTableHeaderComponent < ViewComponent::Base
  Column = Struct.new(:css_class, :label, :sublabel, :label_hidden, :title, :data,
                      :sort_toggle, keyword_init: true)

  # A heading sits the way its column's content does: text starts at the
  # left, a badge, a select or an icon stands in the middle.
  TEXT_COLUMNS = [:team, :talk, :note, :graded].freeze

  # About two lines of a task column's heading.
  TASK_LABEL_LENGTH = 20

  # `sortable_names` turns the name heading into a switch between the
  # table's own order and an alphabetical one; marking_sort.controller.js
  # does the sorting.
  def initialize(assessable:, layout:, sortable_names: false)
    @assessable = assessable
    @layout = layout
    @sortable_names = sortable_names
    @assessment = assessable.assessment
    super()
  end

  def columns
    @layout.columns.flat_map { |column| build(column) }
  end

  private

    def build(column)
      case column
      when :tasks then tasks.map { |task| task_column(task) }
      when :total then total_column
      when :save then save_column
      else plain_column(column)
      end
    end

    def tasks
      @assessment&.persisted_tasks || []
    end

    def plain_column(column)
      classes = [("text-center" unless TEXT_COLUMNS.include?(column)),
                 @layout.column_class(column), "grade-th"]
      Column.new(css_class: classes.compact.join(" "),
                 label: label_for(column),
                 sublabel: sublabel_for(column),
                 data: data_for(column),
                 sort_toggle: @sortable_names && column == :team)
    end

    # Read by marking_table.controller.js, which notices when a row carries
    # a newer threshold.
    def data_for(column)
      { passing_points: @assessable.passing_points } if column == :passed
    end

    def label_for(column)
      case column
      when :team then team_label
      when :talk then t("basics.talk")
      when :tutorial then t("basics.tutorial")
      when :status, :status_compact then t("assessment.grading_tutorial.status")
      when :hand_in then t("basics.submission")
      when :correction then t("basics.correction")
      when :value then t("assessment.achievements.marking.value")
      when :passed then t("assessment.test.passed_column")
      else t("assessment.grade_talk_row.#{column}")
      end
    end

    def team_label
      case @assessable
      when Talk then t("assessment.grade_talk_row.speaker")
      when Exam, Achievement then t("basics.name")
      else t("basics.team")
      end
    end

    # A correction may be any type the uploader takes, whatever the sheet
    # asked for; only the hand-in's type is known here.
    def sublabel_for(column)
      case column
      when :hand_in then "(#{@assessable.accepted_file_type})"
      when :value then threshold_label
      when :passed then passing_label
      end
    end

    def passing_label
      points = number_with_precision(@assessable.passing_points,
                                     precision: 2, strip_insignificant_zeros: true)
      "(#{t("assessment.test.passed_from", points: points)})"
    end

    # What the value is measured against, over the column that takes it.
    def threshold_label
      return if @assessable.boolean? || @assessable.threshold.blank?

      unit = @assessable.percentage? ? " %" : ""
      "(#{t("assessment.achievements.marking.threshold")} #{format_threshold}#{unit})"
    end

    def format_threshold
      @assessable.threshold.to_s.sub(/\.0+\z/, "")
    end

    # A long task name would widen its column, so the heading keeps the
    # start and the title the whole name.
    def task_column(task)
      Column.new(
        css_class: "text-center #{@layout.column_class(:task)} grade-th",
        label: truncate(task.label, length: TASK_LABEL_LENGTH, separator: " ", omission: "…"),
        title: (task.label if task.label.length > TASK_LABEL_LENGTH),
        sublabel: "(#{task.max_points || 0} #{t("assessment.grading_tutorial.max_points")})"
      )
    end

    def total_column
      Column.new(
        css_class: "text-center #{@layout.column_class(:total)} grade-th",
        label: t("assessment.grading_tutorial.total_points"),
        sublabel: "(#{@assessment&.effective_total_points || 0} " \
                  "#{t("assessment.grading_tutorial.max_points")})"
      )
    end

    # Keep the save column label for screen readers; the visible buttons
    # already identify the actions with icons.
    def save_column
      Column.new(css_class: "text-center #{@layout.column_class(:save)} grade-th",
                 label: t("buttons.save"),
                 label_hidden: true)
    end
end
