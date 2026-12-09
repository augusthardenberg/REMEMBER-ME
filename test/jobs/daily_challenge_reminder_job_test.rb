require "test_helper"

class DailyChallengeReminderJobTest < ActiveJob::TestCase
  setup do
    @user = User.create!(email: "maria@example.com", password: "secret123", username: "maria",
                         name: "Maria", last_name: "Cruz", phone_number: "+351 915 000 000")
    @contact = @user.contacts.create!(first_name: "Ana", phone_number: "+351 912 345 678")
    @user.push_subscriptions.create!(endpoint: "https://push.example.com/1", p256dh: "key", auth: "secret")

    @sent = []
    sent = @sent
    @original = WebPush.method(:payload_send)
    WebPush.define_singleton_method(:payload_send) { |**options| sent << options }
  end

  teardown do
    original = @original
    WebPush.define_singleton_method(:payload_send) { |**options| original.call(**options) }
  end

  test "reminds users who haven't spun today's challenge" do
    DailyChallengeReminderJob.perform_now

    assert_equal 1, @sent.size
    assert_equal "https://push.example.com/1", @sent.first[:endpoint]
    payload = JSON.parse(@sent.first[:message])
    assert_equal DailyChallengeReminderJob::TITLE, payload["title"]
    assert_equal "/challenge", payload.dig("options", "data", "path")
  end

  test "skips users who already have today's challenge" do
    @contact.challenges.create!(category: "message", content: "Hi", status: "created")
    DailyChallengeReminderJob.perform_now
    assert_empty @sent
  end

  test "force reminds users who already have today's challenge (rails push:remind, demo day)" do
    @contact.challenges.create!(category: "message", content: "Hi", status: "created")
    assert_equal 1, DailyChallengeReminderJob.perform_now(force: true)
    assert_equal 1, @sent.size
  end

  test "forgets subscriptions the browser has dropped" do
    WebPush.define_singleton_method(:payload_send) do |**|
      raise WebPush::ExpiredSubscription.new(Struct.new(:body).new(""), "push.example.com")
    end
    DailyChallengeReminderJob.perform_now
    assert_empty @user.push_subscriptions.reload
  end
end
