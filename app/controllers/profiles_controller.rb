class ProfilesController < ApplicationController
  before_action :set_user

  def show
    @contacts_count = current_user.contacts.count
    @favourites_count = current_user.contacts.where(favourite: true).count
    completed = current_user.challenges.completed
    @memories_count = completed.count
    @reconnected_count = completed.distinct.count(:contact_id)
    authorize @user, policy_class: ProfilePolicy
  end

  def edit
    authorize @user, policy_class: ProfilePolicy
  end

  def update
    authorize @user, policy_class: ProfilePolicy
    saved = if sensitive_change?
              # Changing email or password requires the current password (Devise)
              @user.update_with_password(profile_params)
              @user.update(profile_params.slice(:photo))
            else
              @user.update(profile_params.slice(:name, :last_name, :username, :photo, :phone_number))
            end

    if saved
      bypass_sign_in(@user) if profile_params[:password].present?
      redirect_to profile_path, notice: "Profile updated!"
    else
      render :edit, status: :unprocessable_entity
    end
  end

  private

  def set_user
    @user = @profile = current_user
  end

  def profile_params
    params.require(:user).permit(:name, :last_name, :username, :email, :password, :password_confirmation,
                                 :current_password, :photo, :phone_number)
  end

  def sensitive_change?
    profile_params[:password].present? ||
      (profile_params[:email].present? && profile_params[:email] != @user.email)
  end
end
