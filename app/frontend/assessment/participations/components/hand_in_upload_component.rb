# The tutor's upload of a hand-in that reached them another way, in the
# hand-in cell of a row nothing was uploaded for: an icon, or the form it
# opens in its place.
class HandInUploadComponent < ViewComponent::Base
  attr_reader :participation, :submission, :errors

  def initialize(participation:, grading_scope_type:, editing: false, submission: nil,
                 errors: [])
    super()
    @participation = participation
    @grading_scope_type = grading_scope_type
    @editing = editing
    @submission = submission
    @errors = errors
  end

  # Once the grace period is over, and only for a sheet that takes files.
  def render?
    return true if @editing

    assignment = participation.assessment.assessable
    tutorial = participation.tutorial
    participation.persisted? && tutorial.present? && assignment.is_a?(Assignment) &&
      assignment.kind_homework? && assignment.requires_submission &&
      assignment.totally_expired? && !participation.exempt? && !participation.absent? &&
      tutorial.correctable_by?(helpers.current_user)
  end

  def editing?
    @editing
  end

  def dom_id
    "hand-in-upload-#{participation.id}"
  end

  def label
    t("assessment.grading_tutorial.upload_hand_in")
  end

  def new_path
    helpers.new_hand_in_upload_path(participation, grading_scope_type: @grading_scope_type)
  end

  def cancel_path
    helpers.cancel_hand_in_upload_path(participation, grading_scope_type: @grading_scope_type)
  end

  def create_path
    helpers.hand_in_upload_path(participation, grading_scope_type: @grading_scope_type)
  end

  def intent
    helpers.upload_intent_token(SubmissionUploader, target: submission,
                                                    action: :upload_for_student)
  end

  def accepted_file_types
    [participation.assessment.assessable.accepted_for_file_input].to_json
  end
end
