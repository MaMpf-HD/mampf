# The marking table of a sheet: a row for every hand-in and one for everybody
# else on the roster. A tutor sees their group, the lecturer every group.
class TutorialMarkingTableComponent < ViewComponent::Base
  def initialize(assignment:, grading_scope: nil)
    super()
    @assignment = assignment
    @lecture = assignment.lecture
    @grading_scope = grading_scope
    if grading_scope.is_a?(Tutorial)
      @tutorial = @grading_scope
      init_tutor_case
    elsif grading_scope.is_a?(Lecture)
      init_teacher_case
    end
  end

  def init_tutor_case
    @mode = "tutor"
    @stack = @assignment.submissions.where(tutorial: @tutorial).proper
                        .order(:last_modification_by_users_at)
                        .includes(:users, { user_submission_joins: :added_by },
                                  tutorial: [:tutors, { lecture: :editors }])
    @non_submitters = @assignment.non_submitters_in_tutorial(@tutorial).by_last_name
    @elsewhere = elsewhere_teams
    @participations_by_user_id =
      preload_participations(@non_submitters, @stack + @elsewhere, groups_of(@non_submitters))
    @addable_members = unmarked(addable(@non_submitters, @tutorial))
  end

  # A tutor reads the teams of their students that another tutorial marks;
  # the marking tutorial counts them in its summary, this one does not.
  def elsewhere_teams
    member_joins = UserSubmissionJoin.where(user_id: @tutorial.members.select(:id))
    @assignment.submissions.proper.where.not(tutorial: @tutorial)
               .where(id: member_joins.select(:submission_id))
               .order(:last_modification_by_users_at)
               .includes(:users, { user_submission_joins: :added_by },
                         tutorial: [:tutors, { lecture: :editors }]).to_a
  end

  def init_teacher_case
    @mode = "teacher"
    @tutorials = @lecture.tutorials
    @stack = @assignment.submissions.proper
                        .order(:last_modification_by_users_at)
                        .includes(:users, { user_submission_joins: :added_by },
                                  tutorial: [:tutors, { lecture: :editors }])
    @submissions_by_tutorial = @stack.group_by(&:tutorial)

    @non_submitters = @assignment.non_submitters_in_tutorials.by_last_name
    # Somebody who left the groups after handing in sits with the group that
    # has the sheet - as a file row or a roster row - not among those in none.
    @non_tutorial_participants = @assignment.applicable_users_not_in_tutorials
                                            .or(@assignment.left_users_with_unheld_work)
                                            .where.not(id: @non_submitters.map(&:id) +
                                                           @stack.flat_map(&:user_ids))
    listed = @non_submitters.to_a + @non_tutorial_participants.to_a
    @participations_by_user_id = preload_participations(listed, @stack, groups_of(listed))

    # Somebody who moved groups after handing in on paper stays with the group
    # that has the sheet; everybody else sits with the group they are in.
    @non_submitters_by_tutorial = @non_submitters.group_by do |user|
      @participations_by_user_id[user.id]&.tutorial || membership_tutorials[user.id]
    end
    @addable_by_tutorial = @non_submitters_by_tutorial.to_h do |tutorial, users|
      [tutorial, unmarked(addable(users, tutorial))]
    end
  end

  # Batch creation avoids per-student inserts and validation queries.
  def preload_participations(non_submitters, submissions, groups)
    return {} unless @assignment.assessment

    assessment = @assignment.assessment
    if @assignment.kind_test?
      return Assessment::ParticipationIndex.rows_for(assessment, non_submitters, groups)
    end

    user_ids = non_submitters.map(&:id) + submissions.flat_map(&:user_ids)
    rows = Assessment::ParticipationIndex.load_rows(assessment, user_ids)
    Assessment::ParticipationIndex.rehome_blank_rows(rows, groups)
    rows
  end

  # The group each listed user is a member of now, nil for none: after the
  # deadline a group's page also lists people who have moved away and left a
  # row behind, so the page's own group is not the answer.
  def groups_of(users)
    users.to_h { |user| [user.id, membership_tutorials[user.id]] }
  end

  # Whoever is marked on a row of their own cannot be put on a team. Read off
  # the rows loaded for the page, so the table needs no query per row.
  def unmarked(users)
    assessment = @assignment.assessment
    return users unless assessment

    users.reject { |user| assessment.marked?(@participations_by_user_id[user.id]) }
  end

  # Whom the add action takes, as Submission#member_candidates: somebody who
  # moved to another group keeps a row here, but joins a team of this group
  # only where teams may span groups.
  def addable(users, tutorial)
    users.select do |user|
      current = membership_tutorials[user.id]
      current && (@lecture.cross_tutorial_teams? || current == tutorial)
    end
  end

  def team_participations(submission)
    submission.users.map { |user| @participations_by_user_id[user.id] }
  end

  # Before the backfill worker has been round there is no participation yet;
  # the row is drawn from an unsaved one, and recording the hand-in saves it.
  # A test's rows are seeded before any is asked for, so this never builds
  # one for a test.
  def participation_for(user, tutorial)
    @participations_by_user_id[user.id] ||=
      Assessment::Participation.new(assessment: @assignment.assessment, user: user,
                                    tutorial: tutorial)
  end

  def grading_enabled?
    @assignment.assessable?
  end

  def layout
    @layout ||= MarkingTableLayout.for(assessable: @assignment, grading_scope: @grading_scope)
  end

  def toolbar
    MarkingToolbarComponent.new(assignment: @assignment, grading_scope: @grading_scope,
                                summary: summary, submissions: @stack,
                                tutorials: @tutorials || [])
  end

  # Every answer that swaps a row out sends the line above the table along,
  # rebuilt from the rows, so the two never disagree.
  def summary
    MarkingSummaryComponent.new(statuses: row_statuses, hand_ins: !@assignment.kind_test?,
                                teams: team_count, extra_parts: passing_parts)
  end

  def passing_parts
    return [] unless @assignment.passing_points

    verdicts = roster_rows.filter_map do |user, tutorial|
      row = participation_for(user, tutorial)
      @assignment.test_verdict(status: row.status, points_total: row.points_total)
    end.tally
    scope = "assessment.grading_tutorial.summary"
    threshold = ActiveSupport::NumberHelper.number_to_rounded(
      @assignment.passing_points, precision: 2, strip_insignificant_zeros: true
    )
    [I18n.t("#{scope}.passing_points", points: threshold),
     I18n.t("#{scope}.passed", count: verdicts.fetch(:passed, 0)),
     I18n.t("#{scope}.failed", count: verdicts.fetch(:failed, 0))]
  end

  # A team row speaks for its first member with a participation, as the row
  # itself does; a file without any participation is still to be marked.
  # The row counts once for each of its members.
  def row_statuses
    from_files = @stack.flat_map do |submission|
      [file_status(submission)] * [submission.users.size, 1].max
    end
    return from_files unless grading_enabled?

    from_rows = roster_rows.map do |user, tutorial|
      participation_for(user, tutorial).display_status
    end
    from_files + from_rows
  end

  # Only worth saying where some file was handed in by more than one person.
  # A refused file puts its people among those who did not hand in, so it is
  # no team behind the hand-ins either.
  def team_count
    handed_in = @stack.select do |submission|
      file_status(submission).in?(MarkingSummaryComponent::HANDED_IN)
    end
    handed_in.size if handed_in.any? { |submission| submission.users.size > 1 }
  end

  def tasks
    @assignment&.assessment&.persisted_tasks || []
  end

  # Where everybody in the table stands alphabetically, by last name as the
  # database sorts it - Ruby folds accents differently. One query for the
  # table; the rows carry the number and the browser sorts by it.
  def name_ranks
    @name_ranks ||= User.where(id: listed_user_ids).by_last_name.ids
                        .each_with_index.to_h
  end

  # A team stands where its first member by name does.
  def team_rank(submission)
    submission.users.filter_map { |user| name_ranks[user.id] }.min
  end

  # The order is remembered per sheet and per table.
  def sort_key
    scope = @tutorial ? "tutorial-#{@tutorial.id}" : "lecture"
    "marking-order-#{@assignment.id}-#{scope}"
  end

  # A sheet from before there were points has file rows only.
  def rows?
    @stack.any? || @elsewhere.present? ||
      (grading_enabled? && (@non_submitters.any? || @non_tutorial_participants.present?))
  end

  private

    def file_status(submission)
      team_participations(submission).compact.first&.display_status || :pending_grading
    end

    def roster_rows
      if @mode == "tutor"
        @non_submitters.map { |user| [user, @tutorial] }
      else
        @non_submitters_by_tutorial.flat_map { |tutorial, users| users.map { |u| [u, tutorial] } } +
          @non_tutorial_participants.map { |user| [user, nil] }
      end
    end

    def listed_user_ids
      submissions = @stack.to_a + @elsewhere.to_a
      submissions.flat_map { |submission| submission.users.map(&:id) } +
        @non_submitters.map(&:id) + @non_tutorial_participants.to_a.map(&:id)
    end

    def membership_tutorials
      @membership_tutorials ||=
        TutorialMembership.where(tutorial: @lecture.tutorials).includes(tutorial: :tutors)
                          .index_by(&:user_id).transform_values(&:tutorial)
    end
end
