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

  test "a photo can be sent without text" do
    sign_in @alice
    assert_difference -> { @chat.chat_messages.count }, 1 do
      post chat_messages_path(@chat),
           params: { chat_message: { body: "", photo: fixture_file_upload("photo.png", "image/png") } }
    end
    message = @chat.chat_messages.last
    assert message.photo.attached?
    assert_predicate message.body, :blank?
  end

  test "a photo can be sent with a caption" do
    sign_in @alice
    post chat_messages_path(@chat),
         params: { chat_message: { body: "Look!", photo: fixture_file_upload("photo.png", "image/png") } }
    message = @chat.chat_messages.last
    assert message.photo.attached?
    assert_equal "Look!", message.body
  end

  test "a file that isn't an image is not saved" do
    sign_in @alice
    assert_no_difference -> { ChatMessage.count } do
      post chat_messages_path(@chat),
           params: { chat_message: { photo: fixture_file_upload("notes.txt", "text/plain") } }
    end
  end

  test "photos show in the chat and as '📷 Photo' in the chat list" do
    @alice.friend_request(@bob) # the chat list only shows friends
    @bob.accept_request(@alice)
    @chat.chat_messages.create!(user: @bob, photo: fixture_file_upload("photo.png", "image/png"))
    sign_in @alice

    get chat_path(@chat)
    assert_select ".rm-bubble.has-photo img.rm-bubble__photo"

    get chats_path
    assert_select ".rm-chat-card__preview", text: /📷 Photo/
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
