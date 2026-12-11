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

  test "index previews the last message and lists new friends (no messages yet) first" do
    dave = create_user("dave")
    @alice.friend_request(dave)
    dave.accept_request(@alice)
    chat = Chat.create!(sender: dave, recipient: @alice)
    chat.chat_messages.create!(user: @alice, body: "First")
    chat.chat_messages.create!(user: dave, body: "Latest from Dave", read_at: Time.current) # read, not answered

    sign_in @alice
    get chats_path
    assert_response :success
    assert_match "Latest from Dave", response.body
    assert_no_match "First", response.body
    assert_match "Your turn", response.body
    assert_operator response.body.index("Bob Test"), :<, response.body.index("Dave Test") # Bob: no chat yet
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

  test "unread messages show a count in the list and the navbar, and opening the chat reads them" do
    chat = Chat.create!(sender: @bob, recipient: @alice)
    chat.chat_messages.create!(user: @bob, body: "Hey")
    chat.chat_messages.create!(user: @bob, body: "Are you there?")
    chat.chat_messages.create!(user: @alice, body: "My own message never counts")

    sign_in @alice
    get chats_path
    assert_select ".rm-chat-card.is-unread .rm-chat-card__unread", text: "2"
    assert_select "#nav-chats-badge:not([hidden])", text: "2"
    assert_match "New!", response.body

    get chat_path(chat)
    assert_equal 0, ChatMessage.unread_for(@alice).count
    assert_select "#nav-chats-badge[hidden]"

    get chats_path
    assert_select ".rm-chat-card.is-unread", count: 0
  end

  test "a hover prefetch of the chat doesn't mark it as read" do
    chat = Chat.create!(sender: @bob, recipient: @alice)
    chat.chat_messages.create!(user: @bob, body: "Hey")

    sign_in @alice
    get chat_path(chat), headers: { "X-Sec-Purpose" => "prefetch" }
    assert_equal 1, ChatMessage.unread_for(@alice).count
  end

  test "voice messages show their length in the chat list" do
    chat = Chat.create!(sender: @bob, recipient: @alice)
    chat.chat_messages.create!(user: @bob, media_duration: 12,
                               media: fixture_file_upload("voice-test.m4a", "audio/mp4"))

    sign_in @alice
    get chats_path
    assert_select ".rm-chat-card__preview", text: /🎤 Voice message · 0:12/
  end

  private

  def create_user(username)
    @phone_seq = @phone_seq.to_i + 1 # WhatsApp number is required and unique
    User.create!(email: "#{username}@example.com", password: "secret123", username: username,
                 phone_number: "+351 960 000 #{format('%03d', @phone_seq)}",
                 name: username.capitalize, last_name: "Test")
  end
end
