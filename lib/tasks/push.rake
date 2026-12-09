namespace :push do
  desc "Send a push notification to every subscribed browser"
  task :notify, %i[title body] => :environment do |_task, args|
    title = args[:title] || "Hello from Rails 👋"
    body = args[:body] || "Sent from a rake task"

    PushSubscription.find_each { |subscription| subscription.push(title:, body:) }
    puts "Sent to #{PushSubscription.count} subscription(s)"
  end

  # Unlike the scheduled 10:00 run, this also reminds users who already have today's challenge,
  # so it works right after `rails user:create_challenge` (demo day).
  desc "Send the daily challenge reminder now to every subscribed user (scheduled run: config/recurring.yml)"
  task remind: :environment do
    abort "Push is off: set VAPID_PUBLIC_KEY and VAPID_PRIVATE_KEY" unless PushSubscription.enabled?

    reminded = DailyChallengeReminderJob.perform_now(force: true)
    puts "Reminder sent to #{reminded} user(s)"
  end
end
