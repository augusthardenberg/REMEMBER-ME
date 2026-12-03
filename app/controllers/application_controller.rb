class ApplicationController < ActionController::Base
  before_action :authenticate_user!
  before_action :configure_permitted_parameters, if: :devise_controller?
  before_action :set_streak
  before_action :set_new_badges
  include Pundit::Authorization

  after_action :verify_authorized, except: :index, unless: :skip_pundit?
  after_action :verify_policy_scoped, only: :index, unless: :skip_pundit?

  rescue_from Pundit::NotAuthorizedError, with: :user_not_authorized

  private

  # The header (rendered by the layout on every page) shows the streak
  def set_streak
    @streak = current_user.calculate_streak if user_signed_in?
  end

  # Badges merit granted that the user hasn't been told about yet (badges_sashes.notified_user).
  # Shown once as a "New badge" toast (shared/_flashes), then marked as notified.
  def set_new_badges
    return unless user_signed_in? && current_user.sash_id
    return unless request.get? && request.format.html?
    return if request.headers["X-Sec-Purpose"] == "prefetch" # Turbo hover-prefetch, may never be shown

    unseen = Merit::BadgesSash.where(sash_id: current_user.sash_id, notified_user: false)
    badge_ids = unseen.pluck(:badge_id)
    return if badge_ids.empty?

    unseen.update_all(notified_user: true)
    @new_badges = Merit::Badge.all.select { |badge| badge_ids.include?(badge.id) }.sort_by(&:id)
  end

  def user_not_authorized
    flash[:alert] = "You are not authorized to perform this action."
    redirect_back_or_to root_path
  end

  def skip_pundit?
    devise_controller? || params[:controller] =~ /(^(rails_)?admin)|(^pages$)|(^whatsapp_webhooks$)/
  end

  protected

  def configure_permitted_parameters
    devise_parameter_sanitizer.permit(:sign_up, keys: %i[email name last_name username photo phone_number])
    devise_parameter_sanitizer.permit(:account_update, keys: %i[email name last_name username photo phone_number])
  end
end
