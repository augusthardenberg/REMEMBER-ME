require "test_helper"

class ChatsControllerTest < ActionDispatch::IntegrationTest
  include Devise::Test::IntegrationHelpers

  setup do
    @alice = create_user("alice")
    @bob = create_user("bob")
    @stranger = create_user("carol")
    @alice.friend_request(@bob)
    @bob.accept_request(@alice)
  end

  test "index lists my friends" do
    sign_in @alice
    get chats_path
    assert_response :success
    assert_match "Bob", response.body
  end

  test "create opens a chat with a friend and reuses it from either side" do
    sign_in @alice
    assert_difference -> { Chat.count }, 1 do
      post chats_path(recipient_id: @bob.id)
    end
    chat = Chat.last
    assert_redirected_to chat_path(chat)

    sign_in @bob
    assert_no_difference -> { Chat.count } do
      post chats_path(recipient_id: @alice.id)
    end
    assert_redirected_to chat_path(chat)
  end

  test "cannot open a chat with someone who isn't a friend" do
    sign_in @alice
    assert_no_difference -> { Chat.count } do
      post chats_path(recipient_id: @stranger.id)
    end
    assert_response :not_found
  end

  test "show displays the messages to participants only" do
    chat = Chat.create!(sender: @alice, recipient: @bob)
    chat.chat_messages.create!(user: @bob, body: "Hey Alice!")

    sign_in @alice
    get chat_path(chat)
    assert_response :success
    assert_match "Hey Alice!", response.body

    sign_in @stranger
    get chat_path(chat)
    assert_response :redirect
  end

  private

  def create_user(username)
    User.create!(email: "#{username}@example.com", password: "secret123", username: username,
                 name: username.capitalize, last_name: "Test")
  end
end
