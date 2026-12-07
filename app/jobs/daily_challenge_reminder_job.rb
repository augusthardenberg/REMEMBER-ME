# Runs once a day (config/recurring.yml): pushes a reminder to every browser of users who
# haven't spun today's challenge yet.
class DailyChallengeReminderJob < ApplicationJob
  TITLE = "Your daily challenge is waiting 🎲".freeze
  BODY = "Spin the roulette and reconnect with someone today.".freeze

  def perform
    return unless PushSubscription.enabled?

    User.where(id: PushSubscription.select(:user_id)).includes(:push_subscriptions).find_each do |user|
      next unless user.challenge_available?

      path = Rails.application.routes.url_helpers.todays_challenge_path
      user.push_subscriptions.each { |subscription| subscription.push(title: TITLE, body: BODY, path:) }
    end
  end
end
