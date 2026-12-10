require "test_helper"

class ChallengesControllerTest < ActionDispatch::IntegrationTest
  include Devise::Test::IntegrationHelpers

  setup do
    @previous = ENV["UNLIMITED_CHALLENGES"]
    @user = User.create!(phone_number: "+351 960 000 003", email: "maria@example.com", password: "secret123",
                         username: "maria", name: "Maria", last_name: "Silva")
    @user.contacts.create!(first_name: "Ana", phone_number: "+351 912 345 678")
    sign_in @user
  end

  teardown { ENV["UNLIMITED_CHALLENGES"] = @previous }

  test "a challenge completed on WhatsApp shows its toast and streak animation once, on the next page" do
    @user.update_columns(pending_notice: "Challenge completed! 🔥", pending_streak_up: true)

    get memories_path
    assert_select ".rm-flashes .alert", text: /Challenge completed! 🔥/
    assert_select ".rm-streak[data-controller='streak']"
    assert_nil @user.reload.pending_notice
    assert_not @user.pending_streak_up

    get memories_path
    assert_select ".rm-flashes .alert", count: 0
    assert_select ".rm-streak[data-controller='streak']", count: 0
  end

  test "one challenge per day by default" do
    ENV["UNLIMITED_CHALLENGES"] = nil

    assert_difference -> { @user.challenges.count }, 1 do
      post challenges_path
    end

    assert_no_difference -> { @user.challenges.count } do
      post challenges_path
    end
    assert_redirected_to root_path
    assert_match "Come back tomorrow", flash[:alert]
  end

  test "home offers a spin once the current challenge is done" do
    ENV["UNLIMITED_CHALLENGES"] = nil
    get root_path
    assert_select "form[action=?]", challenges_path

    post challenges_path
    Challenge.last.update!(status: "completed")
    get root_path
    assert_select "form[action=?]", challenges_path, 0
    assert_includes response.body, "Come back tomorrow"
  end

  test "unlimited challenges with UNLIMITED_CHALLENGES=true" do
    skip "Unlimited mode is parked for now (see User#challenge_available?)"
    ENV["UNLIMITED_CHALLENGES"] = "true"

    assert_difference -> { @user.challenges.count }, 5 do
      5.times do
        post challenges_path
        Challenge.last.update!(status: "completed")
      end
    end

    get root_path
    assert_includes response.body, "Test mode"
    assert_select "form[action=?]", challenges_path
  end

  test "spinning the roulette opens the challenge, which links to the friend's chat" do
    ENV["UNLIMITED_CHALLENGES"] = "true"
    assert_no_enqueued_jobs { post challenges_path } # nothing is sent from the app's WhatsApp number

    challenge = Challenge.last
    get challenge_path(challenge)
    expected = challenge.category == "call" ? "tel:+351912345678" : "https://wa.me/351912345678"
    assert_select "a[href=?][target=_blank]", expected
  end

  test "asks for the friend's number when it is missing" do
    ENV["UNLIMITED_CHALLENGES"] = "true"
    @user.contacts.first.update!(phone_number: nil)
    post challenges_path
    get challenge_path(Challenge.last)
    assert_select "a[href=?]", edit_contact_path(@user.contacts.first)
  end

  test "memories show the friend's first chat reply after each challenge" do
    friend = User.create!(phone_number: "+351 960 000 099", email: "joao@example.com", password: "secret123",
                          username: "joao", name: "Joao", last_name: "Costa")
    contact = @user.contact_for!(friend)
    chat = Chat.create!(sender: @user, recipient: friend)

    travel_to 2.days.ago do
      Challenge.create!(contact: contact, status: "completed", bonus: true, content: "Call Joao")
    end
    travel_to 2.days.ago + 1.hour do
      chat.chat_messages.create!(user: @user, body: "Hey Joao!")         # mine, not a reply
      chat.chat_messages.create!(user: friend, body: "So good to hear from you")
      chat.chat_messages.create!(user: friend, body: "Second reply")     # not the first
    end
    travel_to 1.day.ago do
      Challenge.create!(contact: contact, status: "completed", bonus: true, content: "Message Joao")
    end
    travel_to 1.day.ago + 1.hour do
      chat.chat_messages.create!(user: friend, body: "Thanks for the message")
    end

    get memories_path
    assert_response :success
    assert_select ".rm-memory__reply", 2
    assert_match "So good to hear from you", response.body
    assert_match "Thanks for the message", response.body
    assert_no_match "Second reply", response.body
    assert_no_match "Hey Joao!", response.body
  end
  test "memories show a photo reply and the friend's profile photo" do
    friend = User.create!(phone_number: "+351 960 000 098", email: "rita@example.com", password: "secret123",
                          username: "rita", name: "Rita", last_name: "Lopes")
    friend.photo.attach(io: file_fixture("photo.png").open, filename: "rita.png", content_type: "image/png")
    contact = @user.contact_for!(friend)
    chat = Chat.create!(sender: @user, recipient: friend)
    travel_to(1.hour.ago) { Challenge.create!(contact: contact, status: "completed", bonus: true, content: "Hi") }
    reply = chat.chat_messages.new(user: friend, body: "Look at this!")
    reply.media.attach(io: file_fixture("photo.png").open, filename: "beach.png", content_type: "image/png")
    reply.save!

    get memories_path
    assert_select ".rm-memory .rm-avatar img.rm-avatar__image"
    assert_select ".rm-memory__reply img.rm-memory__reply-photo"
    assert_select ".rm-memory__reply p", text: "“Look at this!”"
  end

  test "memories show the friend's first WhatsApp reply, never the user's own message" do
    challenge = Challenge.create!(contact: @user.contacts.first, status: "completed", content: "Message Ana")
    # the user wrote first, from their own linked number
    challenge.messages.create!(user: @user, phone_number: @user.whatsapp_number, content: "Hey Ana!",
                               sent_at: 3.hours.ago)
    challenge.messages.create!(user: @user, phone_number: "351912345678", content: "Long time no see!",
                               sent_at: 2.hours.ago)
    challenge.messages.create!(user: @user, phone_number: "351912345678", content: "Second", sent_at: 1.hour.ago)

    get memories_path
    assert_select ".rm-memory__reply p", text: "“Long time no see!”"
    assert_select ".rm-memory__reply-source--whatsapp", text: /Ana replied on WhatsApp/
    assert_select ".rm-memory.rm-hue-#{(challenge.contact.id % 6) + 1}" # not on the app: colour from the contact
    assert_no_match "Hey Ana!", response.body
    assert_no_match "Second", response.body
  end

  test "memories show a friend's WhatsApp photo with its caption" do
    challenge = Challenge.create!(contact: @user.contacts.first, status: "completed", content: "Message Ana")
    photo = challenge.messages.new(user: @user, phone_number: "351912345678", kind: "image", content: "Guess where!",
                                   sent_at: 1.hour.ago)
    photo.media.attach(io: file_fixture("photo.png").open, filename: "beach.png", content_type: "image/png")
    photo.save!

    get memories_path
    assert_select ".rm-memory__reply img.rm-memory__reply-photo"
    assert_select ".rm-memory__reply p", text: "“Guess where!”"
    assert_select ".rm-memory__reply-source--whatsapp", text: /Ana replied on WhatsApp/
  end

  test "memories play a friend's WhatsApp video or voice note" do
    contact = @user.contacts.first
    video_challenge = Challenge.create!(contact:, status: "completed", content: "Video Ana")
    video = video_challenge.messages.new(user: @user, phone_number: "351912345678", kind: "video", sent_at: 1.hour.ago)
    video.media.attach(io: file_fixture("clip.mp4").open, filename: "clip.mp4", content_type: "video/mp4")
    video.save!
    voice_challenge = Challenge.create!(contact:, status: "completed", content: "Call Ana")
    voice = voice_challenge.messages.new(user: @user, phone_number: "351912345678", kind: "audio", sent_at: 1.hour.ago)
    voice.media.attach(io: file_fixture("voice-test.m4a").open, filename: "voice.m4a", content_type: "audio/mp4")
    voice.save!

    get memories_path
    assert_select ".rm-memory__reply video.rm-memory__reply-video[controls]"
    assert_select ".rm-memory__reply .rm-voice[data-controller='voice-note'] audio"
    assert_no_match "🎥 Video", response.body # the player replaces the text preview
  end

  test "memories fall back to a text preview when a WhatsApp file couldn't be downloaded" do
    challenge = Challenge.create!(contact: @user.contacts.first, status: "completed", content: "Message Ana")
    challenge.messages.create!(user: @user, phone_number: "351912345678", kind: "audio", sent_at: 1.hour.ago)

    get memories_path
    assert_select ".rm-memory__reply p", text: "“🎤 Voice message”"
    assert_select ".rm-memory__reply audio", 0
  end

  test "memories show whichever channel the friend replied in first" do
    friend = User.create!(phone_number: "+351 960 000 097", email: "rui@example.com", password: "secret123",
                          username: "rui", name: "Rui", last_name: "Alves")
    contact = @user.contact_for!(friend)
    chat = Chat.create!(sender: @user, recipient: friend)
    travel_to(3.hours.ago) { @challenge = Challenge.create!(contact:, status: "completed", bonus: true, content: "Hi") }
    @challenge.messages.create!(user: @user, phone_number: friend.whatsapp_number, content: "On WhatsApp",
                                sent_at: 2.hours.ago)
    travel_to(1.hour.ago) { chat.chat_messages.create!(user: friend, body: "In the app") }

    get memories_path
    assert_select ".rm-memory__reply-source--whatsapp", text: /Rui replied on WhatsApp/
    assert_no_match "In the app", response.body

    @challenge.messages.update_all(sent_at: 30.minutes.ago) # now the chat reply came first
    get memories_path
    assert_select ".rm-memory__reply-source--app", text: /Rui replied in the app/
    assert_no_match "On WhatsApp", response.body
  end

  test "memories show replies for challenges that aren't completed yet" do
    challenge = Challenge.create!(contact: @user.contacts.first, status: "created", content: "Message Ana")
    challenge.messages.create!(user: @user, phone_number: "351912345678", content: "Hello!", sent_at: 1.minute.ago)

    get memories_path
    assert_select ".rm-memory__reply p", text: "“Hello!”"
  end

  test "the friend's bonus challenge announcement isn't shown as their reply" do
    friend = User.create!(phone_number: "+351 960 000 096", email: "eva@example.com", password: "secret123",
                          username: "eva", name: "Eva", last_name: "Reis")
    contact = @user.contact_for!(friend)
    chat = Chat.create!(sender: @user, recipient: friend)
    travel_to(3.hours.ago) { Challenge.create!(contact:, status: "created", bonus: true, content: "Hi") }
    travel_to(2.hours.ago) { chat.chat_messages.create!(user: friend, body: ChatMessage::BONUS_ANNOUNCEMENT) }
    travel_to(1.hour.ago) do
      photo = chat.chat_messages.new(user: friend)
      photo.media.attach(io: file_fixture("photo.png").open, filename: "beach.png", content_type: "image/png")
      photo.save!
    end

    get memories_path
    assert_select ".rm-memory__reply img.rm-memory__reply-photo"
    assert_select ".rm-memory__reply-source--app", text: /Eva replied in the app/
    assert_select ".rm-memory.rm-hue-#{(friend.id % 6) + 1}" # same colour as Eva's chat
    assert_no_match "Stay tuned", response.body
  end

  test "revealing the name on home is remembered, and the card once it's scratched" do
    ENV["UNLIMITED_CHALLENGES"] = nil
    post challenges_path
    challenge = Challenge.last

    get root_path
    assert_select ".rm-reveal.is-revealed", 0
    assert_select "a.rm-btn[aria-disabled=true]"

    patch discover_challenge_path(challenge), params: { step: "name" }, as: :json
    assert_response :no_content
    assert challenge.reload.discovered_name?

    get root_path
    assert_select ".rm-reveal.is-revealed"
    assert_select "a.rm-btn.is-active[href=?]", challenge_path(challenge)
    assert_select "a.rm-btn[aria-disabled]", 0

    get challenge_path(challenge)
    assert_select ".rm-scratch.is-revealed", 0

    patch discover_challenge_path(challenge), params: { step: "all" }, as: :json
    assert challenge.reload.discovered_all?

    get challenge_path(challenge)
    assert_select ".rm-scratch.is-revealed"
    assert_select ".rm-scratch__actions[hidden]", 0

    get root_path
    assert_select ".rm-challenge-mini", text: /#{Regexp.escape(challenge.content)}/
    assert_select ".rm-reveal", 0
  end

  test "discovery never goes back and ignores unknown steps" do
    post challenges_path
    challenge = Challenge.last

    patch discover_challenge_path(challenge), params: { step: "all" }, as: :json
    patch discover_challenge_path(challenge), params: { step: "name" }, as: :json
    patch discover_challenge_path(challenge), params: { step: "bogus" }, as: :json
    assert challenge.reload.discovered_all?
  end

  test "can't discover someone else's challenge" do
    other = User.create!(phone_number: "+351 960 000 099", email: "other@example.com", password: "secret123",
                         username: "other", name: "Other", last_name: "User")
    challenge = other.contacts.create!(first_name: "Rui", phone_number: "+351 912 000 111")
                     .challenges.create!(status: "created", content: "Say hi")

    patch discover_challenge_path(challenge), params: { step: "name" }, as: :json
    assert_response :not_found
    assert_nil challenge.reload.discovered
  end
end
