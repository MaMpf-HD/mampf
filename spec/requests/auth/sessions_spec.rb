require "rails_helper"

RSpec.describe("Auth sessions", type: :request) do
  let(:password) { "correct-horse-battery-staple" }
  let(:user) { create(:confirmed_user, password: password) }
  let(:unlock_in_words) do
    ActionController::Base.helpers.distance_of_time_in_words(
      Time.current,
      Time.current + Devise.unlock_in
    )
  end

  describe "DELETE /users/sign_out" do
    it "has the browser clear its stored site data" do
      sign_in user

      delete destroy_user_session_path

      expect(response.headers["Clear-Site-Data"]).to eq("\"storage\"")
    end
  end

  describe "POST /users/sign_in" do
    it "sends a first-time visitor to their profile" do
      post user_session_path, params: {
        user: { email: user.email, password: password }
      }

      expect(response).to redirect_to(edit_profile_path)
      expect(flash[:notice]).to eq(I18n.t("profile.please_update"))
    end

    it "leaves the profile notice out while the personal data question is open" do
      user.update!(personal_data_confirmed_at: nil)

      post user_session_path, params: {
        user: { email: user.email, password: password }
      }

      expect(flash[:notice]).to be_nil
    end

    it "redirects returning users to the start page" do
      post user_session_path, params: {
        user: { email: user.email, password: password }
      }
      delete destroy_user_session_path

      post user_session_path, params: {
        user: { email: user.email, password: password }
      }

      expect(response).to redirect_to(root_path)
      expect(flash[:notice]).to be_nil
    end

    it "redirects users back to the stored location" do
      get comments_path
      expect(response).to redirect_to(new_user_session_path)

      post user_session_path, params: {
        user: { email: user.email, password: password }
      }

      expect(response).to redirect_to(comments_path)
    end

    it "redirects stale users to the password change form before restoring their target" do
      # rubocop:disable Rails/SkipsModelValidations
      user.update_columns(password_policy_version: 0, password_changed_at: nil)
      # rubocop:enable Rails/SkipsModelValidations
      get comments_path
      expect(response).to redirect_to(new_user_session_path)

      post user_session_path, params: {
        user: { email: user.email, password: user.password }
      }

      expect(response).to redirect_to(edit_user_registration_path)

      put user_registration_path, params: {
        user: {
          email: user.email,
          current_password: user.password,
          password: "updated-super-secure-passphrase",
          password_confirmation: "updated-super-secure-passphrase"
        }
      }

      expect(response).to redirect_to(comments_path)
      expect(user.reload.password_change_required?).to be(false)
    end

    it "does not sign in users with invalid credentials" do
      post user_session_path, params: {
        user: { email: user.email, password: "wrong-password" }
      }

      expect(response).to have_http_status(:unprocessable_content)
      expect(response.body).to include("id=\"login-form\"")
    end

    it "renders a Turbo Stream flash for invalid credentials" do
      post user_session_path,
           params: { user: { email: user.email, password: "wrong-password" } },
           as: :turbo_stream

      expect(response).to have_http_status(:unprocessable_content)
      expect(response.media_type).to eq(Mime[:turbo_stream].to_s)
      expect(response.body).to include(I18n.t("devise.failure.invalid"))
    end

    it "renders a Turbo Stream flash for locked accounts" do
      user.lock_access!

      post user_session_path,
           params: { user: { email: user.email, password: password } },
           as: :turbo_stream

      expect(response).to have_http_status(:unprocessable_content)
      expect(response.media_type).to eq(Mime[:turbo_stream].to_s)
      expect(response.body).to include(
        I18n.t("devise.failure.locked_with_email_and_time",
               unlock_in: unlock_in_words)
      )
    end

    it "keeps the failure generic when a locked account is guessed at" do
      user.lock_access!

      post user_session_path,
           params: { user: { email: user.email, password: "wrong-password" } },
           as: :turbo_stream

      expect(response.body).to include(I18n.t("devise.failure.invalid"))
      expect(response.body).not_to include("locked")
    end

    it "answers alike for a locked account and an unknown address" do
      user.lock_access!

      post user_session_path,
           params: { user: { email: user.email, password: "wrong-password" } },
           as: :turbo_stream
      locked_account = response.body

      post user_session_path,
           params: { user: { email: "no-such-user@example.com",
                             password: "wrong-password" } },
           as: :turbo_stream

      expect(response.body).to eq(locked_account)
    end

    it "answers in the language the visitor picked" do
      get new_user_session_path, params: { locale: "en" }

      post user_session_path,
           params: { user: { email: user.email, password: "wrong-password" } },
           as: :turbo_stream

      expect(response.body).to include(
        I18n.t("devise.failure.invalid", locale: :en)
      )
    end

    it "stops answering after the per-source limit (AUTH-01)" do
      Rails.cache.clear
      params = { user: { email: user.email, password: "wrong-password" } }

      11.times { post(user_session_path, params: params, as: :turbo_stream) }

      wait = ActionController::Base.helpers.distance_of_time_in_words(
        SessionsController::THROTTLE_WINDOW
      )
      expect(response.body).to include(
        I18n.t("devise.failure.too_many_requests", wait: wait)
      )
    end

    it "counts padded spellings of an address into the same limit" do
      Rails.cache.clear
      params = { user: { email: user.email, password: "wrong-password" } }
      padded = { user: { email: " #{user.email.upcase} ",
                         password: "wrong-password" } }

      10.times { post(user_session_path, params: params, as: :turbo_stream) }
      post(user_session_path, params: padded, as: :turbo_stream)

      wait = ActionController::Base.helpers.distance_of_time_in_words(
        SessionsController::THROTTLE_WINDOW
      )
      expect(response.body).to include(
        I18n.t("devise.failure.too_many_requests", wait: wait)
      )
    end

    it "explains the lock on the html path as well" do
      user.lock_access!

      post user_session_path, params: {
        user: { email: user.email, password: password }
      }

      expect(flash[:alert]).to eq(
        I18n.t("devise.failure.locked_with_email_and_time",
               unlock_in: unlock_in_words)
      )
    end

    it "keeps the failure generic for an unconfirmed account" do
      user.update!(confirmed_at: nil)

      post user_session_path,
           params: { user: { email: user.email, password: password } },
           as: :turbo_stream

      expect(flash[:alert]).to eq(I18n.t("devise.failure.invalid"))
    end

    it "keeps it generic on the html path too" do
      user.update!(confirmed_at: nil)

      post user_session_path, params: {
        user: { email: user.email, password: password }
      }

      expect(flash[:alert]).to eq(I18n.t("devise.failure.invalid"))
    end

    it "does not warn about the last attempt before lockout" do
      user.update!(failed_attempts: user.class.maximum_attempts - 2)

      post user_session_path,
           params: { user: { email: user.email, password: "wrong-password" } },
           as: :turbo_stream

      expect(response.body).to include(I18n.t("devise.failure.invalid"))
      expect(response.body).not_to include(I18n.t("devise.failure.last_attempt"))
    end
  end

  describe "a banned account" do
    let(:admin) { create(:confirmed_user, admin: true) }

    it "keeps the failure generic at the sign-in" do
      user.ban(by: admin, reason: "Misuse of exam data")

      post user_session_path, params: {
        user: { email: user.email, password: password }
      }

      expect(flash[:alert]).to eq(I18n.t("devise.failure.invalid"))
      get comments_path
      expect(response).to redirect_to(new_user_session_path)
    end

    it "ends a running session with its next request" do
      post user_session_path, params: {
        user: { email: user.email, password: password }
      }
      user.ban(by: admin, reason: "Misuse of exam data")

      get comments_path

      expect(response).to redirect_to(new_user_session_path)
      expect(flash[:alert]).to eq(I18n.t("devise.failure.banned"))
    end

    it "stays out after resetting the password" do
      user.ban(by: admin, reason: "Misuse of exam data")
      token = user.send_reset_password_instructions
      new_password = "zitrone-diskette-vorhang-42"

      put user_password_path, params: {
        user: { reset_password_token: token, password: new_password,
                password_confirmation: new_password }
      }
      expect(user.reload.valid_password?(new_password)).to be(true)
      get comments_path

      expect(response).to redirect_to(new_user_session_path)
    end
  end

  describe "sign out" do
    before do
      post user_session_path, params: {
        user: { email: user.email, password: password }
      }
    end

    it "signs users out via DELETE" do
      delete destroy_user_session_path

      expect(response).to redirect_to(root_path)

      get comments_path
      expect(response).to redirect_to(new_user_session_path)
    end

    it "allows stale users to sign out" do
      # rubocop:disable Rails/SkipsModelValidations
      user.update_columns(password_policy_version: 0, password_changed_at: nil)
      # rubocop:enable Rails/SkipsModelValidations

      delete destroy_user_session_path

      expect(response).to redirect_to(root_path)
    end
  end
end
