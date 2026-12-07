class PushSubscriptionsController < ApplicationController
  # Only ever saves the signed-in user's own browser subscription, so there is nothing for Pundit to check
  skip_after_action :verify_authorized, :verify_policy_scoped, raise: false

  def create
    subscription = PushSubscription.find_or_initialize_by(endpoint: params.require(:endpoint))
    # A browser shared by two accounts belongs to whoever subscribed last
    subscription.update!(user: current_user, p256dh: params.dig(:keys, :p256dh), auth: params.dig(:keys, :auth))
    head :created
  end

  # Turning reminders off: the browser sends the endpoint it just unsubscribed
  def destroy
    current_user.push_subscriptions.find_by(endpoint: params.require(:endpoint))&.destroy
    head :no_content
  end
end
