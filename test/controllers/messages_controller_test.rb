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
           params: { chat_message: { body: "", media: fixture_file_upload("photo.png", "image/png") } }
    end
    message = @chat.chat_messages.last
    assert message.media.attached?
    assert_predicate message.body, :blank?
  end

  test "a photo can be sent with a caption" do
    sign_in @alice
    post chat_messages_path(@chat),
         params: { chat_message: { body: "Look!", media: fixture_file_upload("photo.png", "image/png") } }
    message = @chat.chat_messages.last
    assert message.media.attached?
    assert_equal "Look!", message.body
  end

  test "a file that isn't an image is not saved" do
    sign_in @alice
    assert_no_difference -> { ChatMessage.count } do
      post chat_messages_path(@chat),
           params: { chat_message: { media: fixture_file_upload("notes.txt", "text/plain") } }
    end
  end

  test "photos show in the chat and as '📷 Photo' in the chat list" do
    @alice.friend_request(@bob) # the chat list only shows friends
    @bob.accept_request(@alice)
    @chat.chat_messages.create!(user: @bob, media: fixture_file_upload("photo.png", "image/png"))
    sign_in @alice

    get chat_path(@chat)
    assert_select ".rm-bubble.has-media.is-image img.rm-bubble__photo"

    get chats_path
    assert_select ".rm-chat-card__preview", text: /📷 Photo/
  end

  test "a video can be sent" do
    sign_in @alice
    post chat_messages_path(@chat),
         params: { chat_message: { media: fixture_file_upload("clip.mp4", "video/mp4") } }
    message = @chat.chat_messages.last
    assert_equal :video, message.media_kind

    get chat_path(@chat)
    assert_select ".rm-bubble.is-video video.rm-bubble__video"
  end

  test "a voice message can be sent and shows in the chat list" do
    @alice.friend_request(@bob) # the chat list only shows friends
    @bob.accept_request(@alice)
    sign_in @alice
    post chat_messages_path(@chat),
         params: { chat_message: { media: fixture_file_upload("voice-test.m4a", "audio/mp4") } }
    assert_equal :audio, @chat.chat_messages.last.media_kind

    get chat_path(@chat)
    assert_select ".rm-bubble.is-audio .rm-voice audio[data-voice-note-target=audio]"
    get chats_path
    assert_select ".rm-chat-card__preview", text: /🎤 Voice message/
  end

  test "the length of a voice message is saved" do
    sign_in @alice
    post chat_messages_path(@chat),
         params: { chat_message: { media: fixture_file_upload("voice-test.m4a", "audio/mp4"), media_duration: "12" } }
    assert_equal 12, @chat.chat_messages.last.media_duration
  end

  test "someone outside the chat cannot post in it" do
    sign_in @stranger
    assert_no_difference -> { ChatMessage.count } do
      post chat_messages_path(@chat), params: { chat_message: { body: "Sneaky" } }
    end
  end

  test "chatting with a friend completes your open challenges with them" do
    contact = @alice.contact_for!(@bob)
    daily = Challenge.create!(contact: contact, status: "created", content: "Say hi")
    bonus = Challenge.create!(contact: contact, status: "started", bonus: true, content: "Send a selfie")
    sign_in @alice
    post chat_messages_path(@chat), params: { chat_message: { body: "Hi Bob!" } }
    assert_predicate daily.reload, :completed?
    assert_predicate bonus.reload, :completed?
    assert_equal "Challenge completed! 🔥", flash[:notice]
  end

  test "chatting doesn't complete challenges with other people" do
    other = @alice.contact_for!(@stranger)
    challenge = Challenge.create!(contact: other, status: "created", content: "Say hi")
    sign_in @alice
    post chat_messages_path(@chat), params: { chat_message: { body: "Hi Bob!" } }
    assert_not challenge.reload.completed?
    assert_nil flash[:notice]
  end

  private

  def create_user(username)
    @phone_seq = @phone_seq.to_i + 1 # WhatsApp number is required and unique
    User.create!(email: "#{username}@example.com", password: "secret123", username: username,
                 phone_number: "+351 960 000 #{format('%03d', @phone_seq)}",
                 name: username.capitalize, last_name: "Test")
  end
end
