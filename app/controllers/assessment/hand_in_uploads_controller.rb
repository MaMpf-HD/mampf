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
    def create
      @submission.manuscript = params.expect(submission: [:manuscript])[:manuscript]
      errors = file_errors
      if errors.any?
        return render turbo_stream: cell_stream(editing: true, errors: errors),
                      status: :unprocessable_content
      end

      unless save_hand_in!
        return respond_with_flash(:alert, t("assessment.grading_tutorial.hand_in_exists"),
                                  status: :unprocessable_content)
      end

      tell_students
      flash.now[:notice] = t("assessment.grading_tutorial.hand_in_uploaded",
                             name: @participation.user.tutorial_name)
      render turbo_stream: [turbo_stream.replace("marking-table", html: render_to_string(table)),
                            stream_flash]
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
        existing = @assignment.submissions
                              .joins(:user_submission_joins)
                              .find_by(user_submission_joins: { user_id: @participation.user_id })
        if existing&.manuscript_data.present?
          return respond_with_flash(:alert, t("assessment.grading_tutorial.hand_in_exists"),
                                    status: :unprocessable_content)
        end

        @submission = existing ||
                      Submission.new(assignment: @assignment, tutorial: @participation.tutorial)
        authorize!(:upload_for_student, @submission)
      end

      def file_errors
        return [t("submission.no_correction_file")] unless @submission.manuscript

        @submission.check_file_properties(@submission.manuscript.metadata, :submission)
                   .values.flatten
      end

      # Somebody else's upload for the same student may have landed meanwhile;
      # the join refuses a second hand-in then.
      def save_hand_in!
        ActiveRecord::Base.transaction do
          @submission.accepted = true
          @submission.uploaded_by = current_user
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
        true
      rescue ActiveRecord::RecordInvalid
        false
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

      def table
        TutorialMarkingTableComponent.new(
          assignment: @assignment,
          grading_scope: grading_table(@submission.tutorial, @lecture)
        )
      end
  end
end
