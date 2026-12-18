module Assessment
  # A hand-in that reached the tutor another way - by e-mail, say, after the
  # upload failed - put onto MaMpf for the student once the grace period is
  # over. From then on it is a hand-in like any other: the correction, the
  # bulk download and the student's own page all find it.
  class HandInUploadsController < ApplicationController
    include GradingTable

    before_action :set_participation
    before_action :refuse_unless_uploadable
    before_action :set_submission

    def current_ability
      @current_ability ||= SubmissionAbility.new(current_user)
    end

    def new
      render turbo_stream: cell_stream(editing: true)
    end

    def cancel
      render turbo_stream: cell_stream(editing: false)
    end

    # Accepted rather than dated back: it did come late, and the tutor is the
    # one saying it counts. Points already entered on a paper record stay.
    # Only the rows it changes are redrawn: points typed into the others and
    # not saved yet stay where they are.
    def create
      manuscript = params.expect(submission: [:manuscript])[:manuscript]
      outcome = ActiveRecord::Base.transaction { store_hand_in(manuscript) }
      if outcome == :exists
        return respond_with_flash(:alert, t("assessment.grading_tutorial.hand_in_exists"),
                                  status: :unprocessable_content)
      end
      if outcome.is_a?(Array)
        return render turbo_stream: cell_stream(editing: true, errors: outcome),
                      status: :unprocessable_content
      end

      tell_students
      flash.now[:notice] = t("assessment.grading_tutorial.hand_in_uploaded",
                             name: @participation.user.tutorial_name)
      render turbo_stream: [*row_streams, summary_stream, stream_flash]
    end

    private

      def set_participation
        @participation = Participation.find(params[:participation_id])
        @assignment = @participation.assessment.assessable
        @lecture = @assignment.lecture
      end

      # A sheet with digital hand-ins, and somebody who is still in the
      # lecture and was neither absent nor excused.
      def refuse_unless_uploadable
        return if @assignment.is_a?(Assignment) && @assignment.kind_homework? &&
                  @assignment.requires_submission &&
                  !@participation.exempt? && !@participation.absent? &&
                  @lecture.left_user_ids.exclude?(@participation.user_id)

        respond_with_flash(:alert, t("assessment.grading_tutorial.hand_in_upload_refused"),
                           status: :unprocessable_content)
      end

      # A team formed with its code but without a file keeps its members; the
      # file goes onto it. Anybody else gets a hand-in of their own, in the
      # group that holds their row.
      def set_submission
        @submission = current_submission
        if @submission.manuscript_data.present?
          return respond_with_flash(:alert, t("assessment.grading_tutorial.hand_in_exists"),
                                    status: :unprocessable_content)
        end
        return if can?(:upload_for_student, @submission)

        # The student moved groups after forming a team in the old one.
        if @submission.persisted?
          return respond_with_flash(:alert, t("assessment.grading_tutorial.hand_in_team_elsewhere"),
                                    status: :unprocessable_content)
        end

        authorize!(:upload_for_student, @submission)
      end

      def current_submission
        @assignment.submissions.joins(:user_submission_joins)
                   .find_by(user_submission_joins: { user_id: @participation.user_id }) ||
          Submission.new(assignment: @assignment, tutorial: @participation.tutorial)
      end

      def file_errors
        return [t("submission.no_correction_file")] unless @submission.manuscript

        @submission.check_file_properties(@submission.manuscript.metadata, :submission)
                   .values.flatten
      end

      # Under the lock on the student's row: a second tutor uploading for them
      # waits here and then finds the first file. The student cannot upload
      # any more - the grace period is over. Returns the file's errors, if any.
      def store_hand_in(manuscript)
        @participation.lock!
        @submission = current_submission
        return :exists if @submission.manuscript_data.present?

        authorize!(:upload_for_student, @submission)
        @submission.lock! if @submission.persisted?
        @submission.manuscript = manuscript
        errors = file_errors
        return errors if errors.any?

        save_hand_in!
        :stored
      end

      # The file's time is the upload's: the bulk download names the file by it.
      def save_hand_in!
        @submission.assign_attributes(accepted: true, uploaded_by: current_user,
                                      last_modification_by_users_at: Time.current)
        if @submission.new_record?
          @submission.user_submission_joins.build(user: @participation.user,
                                                  added_by: current_user)
        end
        @submission.save!
        # Read again: the team-size check asked while the hand-in was new
        # and left the association holding nobody.
        @submission.users.reload.each do |user|
          SubmissionGraderService.init_participation(@participation.assessment, user,
                                                     @submission.tutorial)
        end
      end

      def tell_students
        @submission.users.each do |user|
          NotificationMailer.with(recipient: user, locale: user.locale, submission: @submission,
                                  user: current_user, filename: @submission.manuscript_filename)
                            .submission_uploaded_by_tutor_email.deliver_later
        end
      end

      def cell_stream(editing:, errors: [])
        cell = HandInUploadComponent.new(participation: @participation,
                                         grading_scope_type: params[:grading_scope_type],
                                         editing: editing, submission: @submission,
                                         errors: errors)
        turbo_stream.replace(cell.dom_id, html: render_to_string(cell))
      end

      # The student's row turns into the hand-in's; a teammate's own row goes,
      # as the team's row speaks for them now.
      def row_streams
        row = SubmissionRowComponent.new(submission: @submission, assignment: @assignment,
                                         grading_scope: grading_scope)
        [turbo_stream.replace(row_id(@participation), html: render_to_string(row)),
         *teammate_row_ids.map { |id| turbo_stream.remove(id) }]
      end

      def teammate_row_ids
        @participation.assessment.assessment_participations
                      .where(user_id: @submission.user_ids - [@participation.user_id])
                      .flat_map do |row|
                        [row_id(row), "points-participation-row-user-#{row.user_id}"]
                      end
      end

      def row_id(participation)
        "points-participation-row-#{participation.id}"
      end

      def summary_stream
        summary = TutorialMarkingTableComponent.new(assignment: @assignment,
                                                    grading_scope: grading_scope).summary
        turbo_stream.replace("marking-summary", html: render_to_string(summary))
      end

      def grading_scope
        @grading_scope ||= grading_table(@submission.tutorial, @lecture)
      end
  end
end
