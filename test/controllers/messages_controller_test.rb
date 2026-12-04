require "test_helper"

class MessagesControllerTest < ActionDispatch::IntegrationTest
  include Devise::Test::IntegrationHelpers

  setup do
    @alice = create_user("alice")
    @bob = create_user("bob")
    @stranger = create_user("carol")
    @chat = Chat.create!(sender: @alice, recipient: @bob)
  end

  test "a participant can send a message" do
    sign_in @bob
    assert_difference -> { @chat.chat_messages.count }, 1 do
      post chat_messages_path(@chat), params: { chat_message: { body: "Hi!" } }
    end
    assert_redirected_to chat_path(@chat)
    assert_equal @bob, @chat.chat_messages.last.user
  end

  test "an empty message is not saved" do
    sign_in @alice
    assert_no_difference -> { ChatMessage.count } do
      post chat_messages_path(@chat), params: { chat_message: { body: "" } }
    end
    assert_redirected_to chat_path(@chat)
  end

  test "someone outside the chat cannot post in it" do
    sign_in @stranger
    assert_no_difference -> { ChatMessage.count } do
      post chat_messages_path(@chat), params: { chat_message: { body: "Sneaky" } }
    end
  end

  private

  def create_user(username)
    @phone_seq = @phone_seq.to_i + 1 # WhatsApp number is required and unique
    User.create!(email: "#{username}@example.com", password: "secret123", username: username,
                 phone_number: "+351 960 000 #{format('%03d', @phone_seq)}",
                 name: username.capitalize, last_name: "Test")
  end
end
