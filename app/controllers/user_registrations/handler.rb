module UserRegistrations
  # Encapsulates the logic for handling user registrations for a campaign,
  # including checks for campaign status, user eligibility, and capacity.
  class Handler
    Result = Struct.new(:success?, :errors)

    def initialize(campaign, user)
      @campaign = campaign
      @user = user
    end

    def check_campaign_open_for_registrations
      return nil if @campaign.open_for_registrations?

      I18n.t("registration.user_registration.messages.campaign_not_opened")
    end

    def check_campaign_open_for_withdraw
      return nil if @campaign.open_for_withdrawals?

      I18n.t("registration.user_registration.messages.campaign_not_opened")
    end

    # Checks if the user is already registered for the same campaign and registration type.
    # only apply for tutorial and talk
    def check_already_registered_current_type(item)
      return nil if item.registerable_type == "Cohort"
      return nil unless @campaign
                        .user_registration_confirmed_for_group_type?(@user,
                                                                     item.registerable_type)

      I18n.t("registration.user_registration.messages.already_registered")
    end

    def check_capacity(item)
      return nil if item.still_has_capacity?

      I18n.t("registration.user_registration.messages.no_slots")
    end

    def check_policies
      return nil if [@campaign.policies_satisfied?(@user, phase: :registration),
                     @campaign.policies_satisfied?(@user, phase: :both)].all?

      I18n.t("registration.user_registration.messages.requirements_not_met")
    end

    def check_lecture_membership(item)
      exam = item.registerable
      return nil unless exam.is_a?(Exam)
      return nil if exam.registrable_by?(@user)

      I18n.t("registration.user_registration.messages.not_on_lecture_roster")
    end

    def check_unremovable_roster_assignment(joining: nil)
      return if joining.present? &&
                !joining.roster_exclusive_within_lecture?

      return unless Rosters::SelfRosterAvailability
                    .new(@campaign.campaignable, @user)
                    .blocked_by_unremovable_assignment?

      I18n.t("registration.user_registration.messages.unremovable_assignment")
    end

    def check_items(pref_items)
      item_ids = pref_items.map(&:id)
      valid_ids = @campaign.registration_items.where(id: item_ids).pluck(:id)
      invalid_ids = item_ids - valid_ids
      return nil unless invalid_ids.any?

      I18n.t("registration.user_registration.messages.invalid_options")
    end

    def check_not_referenced_as_prerequisite
      prereq_policies = Registration::Policy.where(
        kind: Registration::Policy.kinds[:prerequisite_campaign],
        config: { "prerequisite_campaign_id" => @campaign.id }
      )

      dependent_campaigns_confirmed = Registration::Campaign
                                      .where(id: prereq_policies
                                      .map(&:registration_campaign_id))
                                      .joins(:user_registrations)
                                      .where(user_registrations: {
                                               user_id: @user.id,
                                               status: Registration::UserRegistration
                                                       .statuses[:confirmed]
                                             })
                                      .distinct
      return unless dependent_campaigns_confirmed.size.positive?

      names = dependent_campaigns_confirmed.pluck(:description)

      I18n.t("registration.user_registration.messages.dependent_campaigns_block_withdrawal",
             names: names.join(", "))
    end
  end
end
