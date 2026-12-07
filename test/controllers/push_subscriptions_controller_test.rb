require "test_helper"

class PushSubscriptionsControllerTest < ActionDispatch::IntegrationTest
  include Devise::Test::IntegrationHelpers

  setup do
    @user = User.create!(email: "maria@example.com", password: "secret123", username: "maria",
                         name: "Maria", last_name: "Cruz", phone_number: "+351 915 000 000")
    sign_in @user
  end

  test "saves the browser subscription for the signed-in user" do
    post push_subscriptions_path,
         params: { endpoint: "https://push.example.com/1", keys: { p256dh: "key", auth: "secret" } }, as: :json

    assert_response :created
    assert_equal ["https://push.example.com/1"], @user.push_subscriptions.pluck(:endpoint)
  end

  test "moves a known browser to the user who subscribed last" do
    other = User.create!(email: "ana@example.com", password: "secret123", username: "ana",
                         name: "Ana", last_name: "Silva", phone_number: "+351 912 345 678")
    other.push_subscriptions.create!(endpoint: "https://push.example.com/1", p256dh: "old", auth: "old")

    post push_subscriptions_path,
         params: { endpoint: "https://push.example.com/1", keys: { p256dh: "key", auth: "secret" } }, as: :json

    assert_equal 1, PushSubscription.count
    assert_equal @user, PushSubscription.first.user
  end

  test "turning off deletes this browser's subscription" do
    @user.push_subscriptions.create!(endpoint: "https://push.example.com/1", p256dh: "key", auth: "secret")

    delete push_subscriptions_path, params: { endpoint: "https://push.example.com/1" }, as: :json

    assert_response :no_content
    assert_empty @user.push_subscriptions.reload
  end

  test "can't delete another user's subscription" do
    other = User.create!(email: "ana@example.com", password: "secret123", username: "ana",
                         name: "Ana", last_name: "Silva", phone_number: "+351 912 345 678")
    other.push_subscriptions.create!(endpoint: "https://push.example.com/2", p256dh: "key", auth: "secret")

    delete push_subscriptions_path, params: { endpoint: "https://push.example.com/2" }, as: :json

    assert_equal 1, other.push_subscriptions.count
  end
end
