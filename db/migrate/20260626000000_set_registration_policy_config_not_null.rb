class SetRegistrationPolicyConfigNotNull < ActiveRecord::Migration[8.0]
  class RegistrationPolicy < ApplicationRecord
  end

  def up
    # rubocop:disable-next Rails/SkipsModelValidations
    RegistrationPolicy.where(config: nil).update_all(config: {})

    change_column_null :registration_policies, :config, false
  end

  def down
    change_column_null :registration_policies, :config, true
  end
end
