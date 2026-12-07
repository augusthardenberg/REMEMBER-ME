require "test_helper"

# The "you have something new" counters for friend requests: navbar 👤, profile row, friends page
class FriendRequestsTest < ActionDispatch::IntegrationTest
  include Devise::Test::IntegrationHelpers

  setup do
    # ProfilesController has no #index, and ApplicationController's `verify_policy_scoped, only: :index`
    # makes that an error in tests (raise_on_missing_callback_actions). Not an issue in the real app.
    @raise_on_missing = ActionController::Base.raise_on_missing_callback_actions
    ActionController::Base.raise_on_missing_callback_actions = false
    @alice = create_user("alice")
    @bob = create_user("bob")
  end

  teardown do
    ActionController::Base.raise_on_missing_callback_actions = @raise_on_missing
  end

  test "a pending request shows on the navbar, the profile row and opens the Requests tab" do
    @bob.friend_request(@alice)
    sign_in @alice

    get root_path
    assert_select "#nav-profile-badge:not([hidden])", text: "1"

    get profile_path
    assert_select "a.rm-menu__item.has-news[href=?]", friends_path(tab: "requests") do
      assert_select ".rm-menu__badge", text: "1"
      assert_select ".rm-menu__sub", text: /1 new friend request/
    end

    get friends_path
    assert_select ".rm-friends-tabs__tab.is-active[data-panel=requests]"
  end

  test "no requests: no counters, and the friends page opens on Find friends" do
    sign_in @alice

    get profile_path
    assert_select "#nav-profile-badge[hidden]"
    assert_select ".rm-menu__badge", count: 0

    get friends_path
    assert_select ".rm-friends-tabs__tab.is-active[data-panel=find]"
  end

  test "accepting or declining clears the counter" do
    @bob.friend_request(@alice)
    carol = create_user("carol")
    carol.friend_request(@alice)
    sign_in @alice

    patch accept_friend_path(@bob)
    delete decline_friend_path(carol)
    get root_path
    assert_select "#nav-profile-badge[hidden]"
  end

  test "sending a request updates the other person's navbar live" do
    sign_in @bob
    assert_turbo_stream_broadcasts [@alice, :nav], count: 1 do
      post add_friend_path(@alice)
    end
  end

  private

  def create_user(username)
    @phone_seq = @phone_seq.to_i + 1 # WhatsApp number is required and unique
    User.create!(email: "#{username}@example.com", password: "secret123", username: username,
                 phone_number: "+351 961 000 #{format('%03d', @phone_seq)}",
                 name: username.capitalize, last_name: "Test")
  end
end
