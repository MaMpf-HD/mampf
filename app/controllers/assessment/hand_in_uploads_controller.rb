module Assessment
  # Lets a tutor upload a hand-in for a student after the grace period, for
  # example one they received by e-mail.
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

    # Redraws only the rows that change, so that unsaved points in other rows
    # are kept.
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

      def refuse_unless_uploadable
        return if @assignment.is_a?(Assignment) && @assignment.kind_homework? &&
                  @assignment.requires_submission &&
                  !@participation.exempt? && !@participation.absent? &&
                  @lecture.left_user_ids.exclude?(@participation.user_id)

        respond_with_flash(:alert, t("assessment.grading_tutorial.hand_in_upload_refused"),
                           status: :unprocessable_content)
      end

      def set_submission
        @submission = current_submission
        if @submission.manuscript_data.present?
          return respond_with_flash(:alert, t("assessment.grading_tutorial.hand_in_exists"),
                                    status: :unprocessable_content)
        end
        return if can?(:upload_for_student, @submission)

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

      # Returns :stored, :exists or the errors of the file. The lock keeps two
      # tutors from uploading for the same student at once.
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

      # `Submission#filename_for_bulk_download` needs `last_modification_by_users_at`.
      def save_hand_in!
        @submission.assign_attributes(accepted: true, uploaded_by: current_user,
                                      last_modification_by_users_at: Time.current)
        if @submission.new_record?
          @submission.user_submission_joins.build(user: @participation.user,
                                                  added_by: current_user)
        end
        @submission.save!
        # Validating the team size has already loaded `users` as empty.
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

      # A team has a single row, so the rows of the teammates are removed.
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
