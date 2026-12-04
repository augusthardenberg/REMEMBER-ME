require "test_helper"

class ChatMessageTest < ActiveSupport::TestCase
  setup do
    @alice = User.create!(phone_number: "+351 960 000 001", email: "alice@example.com", password: "secret123", username: "alice",
                          name: "Alice", last_name: "Test")
    @bob = User.create!(phone_number: "+351 960 000 002", email: "bob@example.com", password: "secret123", username: "bob",
                        name: "Bob", last_name: "Test")
    @chat = Chat.create!(sender: @alice, recipient: @bob)
  end

  test "a new message refreshes the chat and both participants' chat lists" do
    @chat.chat_messages.create!(user: @alice, body: "Hi Bob")

    assert_turbo_stream_broadcasts @chat, count: 1
    assert_turbo_stream_broadcasts [@alice, :chats], count: 1
    assert_turbo_stream_broadcasts [@bob, :chats], count: 1
  end
end
