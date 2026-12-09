# Runs once a day (config/recurring.yml): pushes a reminder to every browser of users who
# haven't spun today's challenge yet.
# force: true (used by `rails push:remind`, e.g. on demo day) reminds every subscribed user, even
# if today's challenge already exists, such as one just created with `rails user:create_challenge`.
# Returns the number of users reminded.
class DailyChallengeReminderJob < ApplicationJob
  TITLE = "Your daily challenge is waiting 🎲".freeze
  BODY = "Spin the roulette and reconnect with someone today.".freeze

  def perform(force: false)
    return 0 unless PushSubscription.enabled?

    path = Rails.application.routes.url_helpers.todays_challenge_path
    users = User.where(id: PushSubscription.select(:user_id)).includes(:push_subscriptions)
    users.find_each.count do |user|
      next false unless force || user.challenge_available?

      user.push_subscriptions.each { |subscription| subscription.push(title: TITLE, body: BODY, path:) }
      true
    end
  end
end
