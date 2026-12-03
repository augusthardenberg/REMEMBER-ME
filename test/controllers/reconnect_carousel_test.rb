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

    assert_select ".rm-reconnect__card", 3
    names = css_select(".rm-reconnect__name").map { |n| n.text.strip }
    assert_equal ["Nuno Test", "Olga Test", "Rita Test"], names
    assert_select ".rm-reconnect__since", text: /haven't chatted yet/
    assert_select ".rm-reconnect__last", text: /long time no see/
  end

  test "no carousel while the daily challenge is still open" do
    Challenge.create!(contact: @me.contacts.first, status: "created")
    get root_path
    assert_select ".rm-reconnect", 0
  end

  test "bonus challenge creates a challenge with the friend and opens your chat" do
    assert_difference -> { @me.challenges.where(bonus: true).count }, 1 do
      post bonus_challenges_path(friend_id: @never.id)
    end

    chat = Chat.between(@me, @never).first
    assert chat, "a bonus challenge should start a chat with the friend"
    assert_redirected_to chat_path(chat)
    assert_equal @never, @me.challenges.last.contact.receiver
  end

  test "bonus challenge reuses an existing chat" do
    existing = Chat.between(@me, @old).first
    assert_no_difference -> { Chat.count } do
      post bonus_challenges_path(friend_id: @old.id)
    end
    assert_redirected_to chat_path(existing)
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

  private

  def create_user(username)
    User.create!(email: "#{username}@example.com", password: "secret123", username: username,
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
