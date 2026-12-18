# The row continued, over the full width: what the tutor wrote per problem on
# the left, the files and who handed them in on the right. Both halves read only
# what the loader already put into the sheet - opening a row must not cost a
# query, which is also why the fold is rendered with the row rather than fetched
# when it opens.
class SheetFoldComponent < ViewComponent::Base
  include ActiveSupport::NumberHelper

  # Where the left half has numbers rather than a sentence.
  ENTERED_STATES = [:marked, :partially_marked].freeze

  # Why there is nothing to show per problem. Every state not named here has
  # simply not been marked yet.
  MISSING_REASONS = {
    no_points: "legacy",
    exempt: "exempt",
    absent: "zero",
    missed: "zero",
    not_recorded: "zero",
    rejected: "zero",
    correction_uploaded: "on_the_correction"
  }.freeze

  attr_reader :sheet

  delegate :submission, :tasks, :late_join_code, to: :sheet

  def initialize(sheet:)
    super()
    @sheet = sheet
  end

  def state
    @state ||= sheet.state
  end

  def test?
    sheet.assignment.kind_test?
  end

  # Somebody in no group has nothing to join from; the helper answers once
  # per lecture for every row on the page.
  def joinable_late?
    sheet.joinable_late? && helpers.rostered_tutorial_for(sheet.assignment.lecture).present?
  end

  def points_entered?
    state.in?(ENTERED_STATES)
  end

  def missing_reason
    t("submission.hub.fold.no_points.#{missing_reason_key}",
      max: format_number(sheet.max_points))
  end

  # "All 16 points are missing from your total" is an explanation, and it is
  # the wrong one for a sheet whose problems have not been set up: nothing was
  # lost there because there was nothing to lose yet.
  def missing_reason_key
    key = MISSING_REASONS.fetch(state, "nothing_yet")
    return "no_tasks" if key == "zero" && !sheet.tasks_set_up?

    key
  end

  def task_label(task, index)
    task.description.presence ||
      t("submission.hub.fold.problem", number: index + 1)
  end

  # A sheet is listed problem by problem as soon as one of them carries a value,
  # so the ones nobody has marked yet share the list. Written as a 0 they would
  # read as "you scored nothing here", which is the opposite of what the state
  # is for - they get a dash, and the reader gets it in words.
  def marked?(task)
    !sheet.points_for(task).nil?
  end

  def task_points(task)
    return "—" unless marked?(task)

    format_number(sheet.points_for(task))
  end

  def task_max_points(task)
    format_number(task.max_points)
  end

  # A problem may be set at 0, and nothing stops a tutor awarding points on it
  # anyway - so the value and the scale are asked separately here too.
  def task_scale?(task)
    task.max_points.to_f.positive?
  end

  def task_reader_label(task)
    return unmarked_reader_label(task) unless marked?(task)

    marked_reader_label(task)
  end

  # Capped rather than proportional: four problems compare better against a
  # short bar than a long one, and a wide bar reads as a figure of its own.
  def task_bar_percentage(task)
    return unless marked?(task) && task_scale?(task)

    [(sheet.points_for(task).to_f / task.max_points * 100).round(2), 100].min
  end

  def correction_filename
    submission&.correction_filename
  end

  def manuscript_filename
    submission&.manuscript_filename
  end

  # The correction has no time of its own to show: `Sheet#marked_at` is when the
  # points were typed, which is a different event from the scan being uploaded -
  # often days apart - and the upload has no timestamp until `corrected_at`
  # arrives. When it does, this is where it goes.
  def handed_in_at
    at = submission && (submission.last_modification_by_users_at ||
                        submission.created_at)
    return unless at

    l(at, format: :file_time)
  end

  # Two links, often the same filename: what tells them apart is the word in
  # front, and that word has to be in the link's own name as well.
  def manuscript_reader_label
    "#{t("submission.hub.fold.handed_in_label")}: #{manuscript_filename}"
  end

  def correction_reader_label
    "#{t("submission.hub.fold.correction_label")}: #{correction_filename}"
  end

  # One submission, two people, two numbers - the team hands in together and is
  # marked apart, and the reader should not read the total as the team's.
  def team_line
    names = sheet.partners.map(&:tutorial_name)
    return if names.empty?

    if points_entered? && !sheet.points.nil?
      t("submission.hub.fold.team_with_points", names: names.to_sentence,
                                                points: format_number(sheet.points))
    else
      t("submission.hub.fold.team", names: names.to_sentence)
    end
  end

  # The person who entered the points, on every marked sheet - a line shown
  # only now and then reads as chance. Without one on record, for older
  # marking or a correction file alone, the tutors of the group that has the
  # hand-in stand in.
  def correctors
    return [] unless sheet.correction_visible?
    return [sheet.grader] if sheet.grader

    submission ? submission.tutorial.tutors.to_a : []
  end

  # The group is named only for its tutors standing in: the person who marked
  # it may be the lecturer, of no group at all. A test comes in without a
  # hand-in, and so without a group to name.
  def corrector_tutorial
    return if sheet.grader || !submission

    t("submission.hub.fold.corrector_tutorial", tutorial: submission.tutorial.title)
  end

  private

    def marked_reader_label(task)
      if task_scale?(task)
        t("submission.hub.points_reader", points: task_points(task),
                                          max: task_max_points(task))
      else
        t("submission.hub.points_reader_no_max", points: task_points(task))
      end
    end

    def unmarked_reader_label(task)
      if task_scale?(task)
        t("submission.hub.fold.problem_unmarked", max: task_max_points(task))
      else
        t("submission.hub.fold.problem_unmarked_no_max")
      end
    end

    def format_number(value)
      number_to_rounded(value || 0, precision: 2,
                                    strip_insignificant_zeros: true)
    end
end
