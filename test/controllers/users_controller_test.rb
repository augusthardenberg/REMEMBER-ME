require "test_helper"

class UsersControllerTest < ActionDispatch::IntegrationTest
  include Devise::Test::IntegrationHelpers

  setup do
    @alice = create_user("alice")
    @bob = create_user("bob")
    @stranger = create_user("carol")
    @alice.friend_request(@bob)
    @bob.accept_request(@alice)
  end

  test "shows a friend's profile with their name and stats" do
    sign_in @alice
    get user_path(@bob)
    assert_response :success
    assert_match "Bob Test", response.body
    assert_match "@bob", response.body
    assert_match "Day streak", response.body
  end

  test "a non-friend's profile is not visible" do
    sign_in @alice
    get user_path(@stranger)
    assert_redirected_to root_path
    assert_equal "You are not authorized to perform this action.", flash[:alert]
  end

  test "someone who sent you a friend request has a visible profile with accept instead of message" do
    @stranger.friend_request(@alice)
    sign_in @alice
    get user_path(@stranger)
    assert_response :success
    assert_select "form[action=?]", accept_friend_path(@stranger)
    assert_select "form[action=?]", chats_path, count: 0
  end

  test "people you sent a request to are still not visible" do
    @alice.friend_request(@stranger)
    sign_in @alice
    get user_path(@stranger)
    assert_redirected_to root_path
  end

  test "requests tab links to the requester's profile" do
    @stranger.friend_request(@alice)
    sign_in @alice
    get friends_path
    assert_select "a[href=?]", user_path(@stranger)
  end

  test "your own id redirects to your profile" do
    sign_in @alice
    get user_path(@alice)
    assert_redirected_to profile_path
  end

  test "requires login" do
    get user_path(@bob)
    assert_redirected_to new_user_session_path
  end

  test "contacts page links friends to their profile, but not other app users" do
    @alice.contact_for!(@bob)
    @alice.contacts.create!(receiver: @stranger, first_name: "Carol", last_name: "Test")
    sign_in @alice
    get contacts_path
    assert_response :success
    assert_select "a[href=?]", user_path(@bob)
    assert_select "a[href=?]", user_path(@stranger), count: 0
  end

  private

  def create_user(username)
    @phone_seq = @phone_seq.to_i + 1 # WhatsApp number is required and unique
    User.create!(email: "#{username}@example.com", password: "secret123", username: username,
                 phone_number: "+351 960 000 #{format('%03d', @phone_seq)}",
                 name: username.capitalize, last_name: "Test")
  end
end
