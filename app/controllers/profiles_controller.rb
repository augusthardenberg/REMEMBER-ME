class ProfilesController < ApplicationController
  before_action :set_user
  before_action :set_contacts, only: :show

  def show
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
              @user.update(profile_params.slice(:name, :photo))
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
    @user = current_user
  end

  def set_contacts
    @contacts = current_user.contacts.order(favourite: :desc, first_name: :asc).to_a
    @total_weight = @contacts.sum(&:roulette_weight)
    @completed_count = current_user.challenges.where(status: "completed").count
  end

  def profile_params
    params.require(:user).permit(:name, :email, :password, :password_confirmation, :current_password, :photo)
  end

  def sensitive_change?
    profile_params[:password].present? ||
      (profile_params[:email].present? && profile_params[:email] != @user.email)
  end
end
