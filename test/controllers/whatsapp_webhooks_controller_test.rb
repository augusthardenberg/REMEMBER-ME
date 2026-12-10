require "test_helper"

class WhatsappWebhooksControllerTest < ActionDispatch::IntegrationTest
  APP_NUMBER = "351960000004".freeze # the demo WhatsApp number, linked to @user
  FRIEND = "351912345678".freeze

  setup do
    @previous_number = ENV["APP_WHATSAPP_NUMBER"]
    ENV["APP_WHATSAPP_NUMBER"] = APP_NUMBER

    @user = User.create!(phone_number: "+351 960 000 004", email: "maria@example.com", password: "secret123",
                         username: "maria", name: "Maria", last_name: "Cruz")
    @contact = @user.contacts.create!(first_name: "Ana", phone_number: "+351 912 345 678")
    @challenge = @contact.challenges.create!(content: "Send Ana a message", status: "started")
  end

  teardown { ENV["APP_WHATSAPP_NUMBER"] = @previous_number }

  test "saves a friend's reply on their latest challenge, with when it was sent" do
    sent = 5.minutes.ago.change(usec: 0)
    assert_difference -> { @user.messages.count }, 1 do
      post_webhook(wa_message(body: "So good to hear from you!", timestamp: sent.to_i))
    end
    assert_response :ok

    message = @user.messages.last
    assert_equal @challenge, message.challenge
    assert_equal "So good to hear from you!", message.content
    assert_equal FRIEND, message.phone_number
    assert_equal sent, message.sent_at
    assert_not message.sent_by?(@user)
  end

  test "saves what the user typed on their phone under the user's own number" do
    post_webhook(wa_message(body: "Hey Ana!", from_me: true))

    message = @user.messages.last
    assert_equal APP_NUMBER, message.phone_number
    assert message.sent_by?(@user)
  end

  test "writing to a friend on WhatsApp completes your open challenges with them" do
    bonus = @contact.challenges.create!(content: "Send Ana a selfie", status: "created", bonus: true)
    other = @user.contacts.create!(first_name: "Rui", phone_number: "+351 913 000 000")
    other_challenge = other.challenges.create!(content: "Call Rui", status: "created")

    refreshes = -> { capture_turbo_stream_broadcasts([@user, :nav]).size }
    before = refreshes.call
    post_webhook(wa_message(body: "Hey Ana, long time!", from_me: true))
    assert_equal before + 1, refreshes.call # whatever page the user has open reloads

    assert_predicate @challenge.reload, :completed?
    assert_predicate bonus.reload, :completed?
    assert_not other_challenge.reload.completed?
  end

  test "completing on WhatsApp does what the Mark as done button does: streak, badges and toast" do
    assert_equal 0, @user.calculate_streak
    post_webhook(wa_message(body: "Hey Ana!", from_me: true))

    @user.reload
    assert_equal 1, @user.calculate_streak
    assert_equal "Challenge completed! 🔥", @user.pending_notice
    assert @user.pending_streak_up
    assert_includes @user.badges.map(&:name), "Baby Challenge" # first challenge completed (badge 9)
  end

  test "the friend writing doesn't complete the challenge, only you writing does" do
    post_webhook(wa_message(body: "Hi! Are you there?"))
    assert_not @challenge.reload.completed?
  end

  test "a message sent before the challenge existed doesn't complete it" do
    post_webhook(wa_message(body: "Old message", from_me: true, timestamp: 1.day.ago.to_i))
    assert_not @challenge.reload.completed?
  end

  test "a photo or voice note you send also completes it" do
    with_media_download(nil) do
      post_webhook(wa_message(body: nil, type: "voice", from_me: true, extra: { voice: { id: "v-9" } }))
    end
    assert_predicate @challenge.reload, :completed?
  end

  test "the same WhatsApp message is only saved once" do
    payload = wa_message(body: "Hi!")
    assert_difference -> { Message.count }, 1 do
      2.times { post_webhook(payload) }
    end
  end

  test "ignores unknown numbers, group chats, messages sent by the app and unsupported types" do
    assert_no_difference -> { Message.count } do
      post_webhook(wa_message(body: "Who's this?", chat_id: "447700900123@s.whatsapp.net"))
      post_webhook(wa_message(body: "Group", chat_id: "1203630@g.us"))
      post_webhook(wa_message(body: "Sent by the app", source: "api"))
      post_webhook(wa_message(body: "", type: "sticker"))
    end
    assert_response :ok
  end

  test "downloads and saves a photo the friend sends, with its caption" do
    image = { id: "media-123", mime_type: "image/png", caption: "Guess where I am!" }
    with_media_download({ io: file_fixture("photo.png").open, content_type: "image/png" }) do |requested|
      post_webhook(wa_message(body: nil, type: "image", extra: { image: image }))
      assert_equal "media-123", requested.last[:id]
    end
    assert_response :ok

    message = @user.messages.last
    assert_equal "image", message.kind
    assert_equal "Guess where I am!", message.content
    assert message.photo?
    assert_equal "image/png", message.media.content_type
  end

  test "keeps a photo message even if the download fails, and retries when Whapi resends it" do
    payload = wa_message(body: nil, type: "image", extra: { image: { id: "media-456", mime_type: "image/jpeg" } })
    with_media_download(nil) { post_webhook(payload) }
    assert_response :ok
    assert_not @user.messages.last.photo?

    with_media_download({ io: file_fixture("photo.png").open, content_type: "image/png" }) { post_webhook(payload) }
    assert @user.messages.last.photo?
    assert_equal 1, @user.messages.count
  end

  test "downloads a video and a voice note the friend sends" do
    with_media_download({ io: file_fixture("clip.mp4").open, content_type: "video/mp4" }) do
      post_webhook(wa_message(body: nil, type: "video", extra: { video: { id: "vid-1", caption: "Look!" } }))
    end
    video = @user.messages.last
    assert_equal :video, video.media_kind
    assert_equal "Look!", video.content

    # WhatsApp voice notes are type "voice", sent as Opus in .ogg
    with_media_download({ io: file_fixture("voice-test.m4a").open, content_type: "audio/ogg; codecs=opus" }) do
      post_webhook(wa_message(body: nil, type: "voice", extra: { voice: { id: "voice-1", seconds: 4 } }))
    end
    voice = @user.messages.last
    assert_equal "audio", voice.kind
    assert_equal :audio, voice.media_kind
    assert voice.media.content_type.start_with?("audio/") # ("; codecs=opus" stripped; Rails re-checks the bytes)
  end

  test "doesn't download files bigger than the limit" do
    requested = nil
    big = { id: "vid-2", file_size: Message::MEDIA_LIMITS["video"] + 1 }
    with_media_download({ io: file_fixture("clip.mp4").open, content_type: "video/mp4" }) do |calls|
      post_webhook(wa_message(body: nil, type: "video", extra: { video: big }))
      requested = calls
    end
    assert_empty requested
    assert_nil @user.messages.last.media_kind
  end

  test "ignores a download that isn't an image" do
    payload = wa_message(body: nil, type: "image", extra: { image: { id: "media-789" } })
    with_media_download({ io: StringIO.new("<html>"), content_type: "text/html" }) { post_webhook(payload) }
    assert_not @user.messages.last.photo?
  end

  test "also accepts the webhook URL without /messages" do
    assert_difference -> { @user.messages.count }, 1 do
      post "/whatsapp/webhook", params: wa_message(body: "Hi from the short URL"), as: :json
    end
    assert_response :ok
  end

  test "opening the webhook URL says whether it is ready" do
    get "/whatsapp/webhook/messages"
    assert_response :ok
    assert_equal "OK", response.body

    ENV["APP_WHATSAPP_NUMBER"] = "999"
    get "/whatsapp/webhook/messages"
    assert_match "Not ready", response.body
  end

  private

  # Replaces Whatsapp.download_media for the block; yields the list of media hashes it was called with
  def with_media_download(result)
    requested = []
    original = Whatsapp.method(:download_media)
    Whatsapp.define_singleton_method(:download_media) { |media| requested << media && result }
    yield requested
  ensure
    Whatsapp.define_singleton_method(:download_media, original)
  end

  def post_webhook(payload)
    post "/whatsapp/webhook/messages", params: payload, as: :json
  end

  def wa_message(body:, chat_id: "#{FRIEND}@s.whatsapp.net", type: "text", from_me: false, source: "mobile",
                 timestamp: Time.current.to_i, extra: {})
    { messages: [{ id: SecureRandom.hex(8), from_me: from_me, type: type, chat_id: chat_id, timestamp: timestamp,
                   from: from_me ? APP_NUMBER : FRIEND, source: source, text: { body: body } }.merge(extra)] }
  end
end
