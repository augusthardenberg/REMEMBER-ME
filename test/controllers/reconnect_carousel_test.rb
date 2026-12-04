require "test_helper"

# Home "reconnect" carousel (shown once the daily challenge is done) and its bonus challenges
class ReconnectCarouselTest < ActionDispatch::IntegrationTest
  include Devise::Test::IntegrationHelpers

  setup do
    @me = create_user("maria")
    @me.contacts.create!(first_name: "Ana")
    @recent = befriend(create_user("rita"))
    @old = befriend(create_user("olga"))
    @never = befriend(create_user("nuno"))

    chat_at(@recent, 1.hour.ago, "see you soon")
    chat_at(@old, 3.weeks.ago, "long time no see")

    # Today's daily challenge, done
    Challenge.create!(contact: @me.contacts.first, status: "completed")
    sign_in @me
  end

  test "home shows friends ordered from longest since you spoke to most recent" do
    get root_path

    assert_select "#rm-reconnect .rm-reconnect__card", 3
    names = css_select("#rm-reconnect .rm-reconnect__name").map { |n| n.text.strip }
    assert_equal ["Nuno Test", "Olga Test", "Rita Test"], names
    assert_select ".rm-reconnect__since", text: /haven't chatted yet/
    assert_select ".rm-reconnect__last", text: /long time no see/
  end

  test "no carousel while the daily challenge is still open" do
    Challenge.create!(contact: @me.contacts.first, status: "created")
    get root_path
    assert_select ".rm-reconnect", 0
  end

  test "bonus challenge creates a challenge with the friend and opens it" do
    assert_difference -> { @me.challenges.where(bonus: true).count }, 1 do
      post bonus_challenges_path(friend_id: @never.id)
    end

    challenge = @me.challenges.where(bonus: true).last
    assert_redirected_to challenge_path(challenge)
    assert_equal @never, challenge.contact.receiver
  end

  test "bonus challenge page offers the in-app chat without creating it upfront" do
    assert_no_difference -> { Chat.count } do
      post bonus_challenges_path(friend_id: @old.id)
    end
    follow_redirect!
    assert_select "form[action=?] input[name=recipient_id][value=?]", chats_path, @old.id.to_s
  end

  test "carousel button starts a bonus challenge with that friend" do
    get root_path
    assert_select "form[action=?]", bonus_challenges_path(friend_id: @never.id)
  end

  test "bonus challenges reuse the friend's contact and don't replace the daily one" do
    contact = @me.contacts.create!(first_name: "Rita", receiver: @recent)
    Challenge.where(contact: @me.contacts.first).delete_all

    assert_no_difference -> { Contact.count } do
      post bonus_challenges_path(friend_id: @recent.id)
    end
    assert_equal contact, Challenge.last.contact
    assert @me.challenge_available?, "a bonus challenge shouldn't use up the daily one"
  end

  test "can't start a bonus challenge with someone who isn't a friend" do
    stranger = create_user("carl")
    post bonus_challenges_path(friend_id: stranger.id)
    assert_response :not_found
  end

  # --- Bonus challenge from inside a chat

  test "chat header starts a bonus challenge with that friend and tells them in the chat" do
    chat = Chat.between(@me, @old).first
    get chat_path(chat)
    assert_select "form[action=?]", bonus_challenges_path(friend_id: @old.id, from: "chat")

    assert_difference -> { chat.chat_messages.count }, 1 do
      post bonus_challenges_path(friend_id: @old.id, from: "chat")
    end
    challenge = @me.challenges.where(bonus: true).last
    assert_redirected_to challenge_path(challenge)
    assert_equal @old, challenge.contact.receiver
    assert_match "bonus challenge", chat.chat_messages.last.body
  end

  test "a second tap continues the open bonus challenge instead of creating another" do
    post bonus_challenges_path(friend_id: @old.id, from: "chat")
    first = @me.challenges.where(bonus: true).last

    assert_no_difference -> { Challenge.count } do
      post bonus_challenges_path(friend_id: @old.id, from: "chat")
    end
    assert_redirected_to challenge_path(first)

    get chat_path(Chat.between(@me, @old).first)
    assert_select "a.rm-chat__bonus.is-open[href=?]", challenge_path(first)
  end

  test "bonus challenge page leads back to the chat, and so does finishing it" do
    chat = Chat.between(@me, @old).first
    post bonus_challenges_path(friend_id: @old.id, from: "chat")
    challenge = @me.challenges.where(bonus: true).last

    get challenge_path(challenge)
    assert_select "a.rm-back[href=?]", chat_path(chat)

    patch challenge_path(challenge), params: { challenge: { status: "completed" } }
    assert_redirected_to chat_path(chat)
    assert_equal "Bonus challenge done! ⚡", flash[:notice]
  end

  private

  def create_user(username)
    @phone_seq = @phone_seq.to_i + 1 # WhatsApp number is required and unique
    User.create!(email: "#{username}@example.com", password: "secret123", username: username,
                 phone_number: "+351 960 000 #{format('%03d', @phone_seq)}",
                 name: username.capitalize, last_name: "Test")
  end

  def befriend(user)
    @me.friend_request(user)
    user.accept_request(@me)
    user
  end

  def chat_at(friend, time, body)
    chat = Chat.create!(sender: @me, recipient: friend)
    chat.chat_messages.create!(user: friend, body: body, created_at: time)
  end
end
