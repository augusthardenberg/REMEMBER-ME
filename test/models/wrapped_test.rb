require "test_helper"

class WrappedTest < ActiveSupport::TestCase
  setup do
    @me = create_user("maria")
    @ana = befriend(create_user("ana"))
    @rui = befriend(create_user("rui"))
    @eva = befriend(create_user("eva"))
  end

  test "ranks friends by messages exchanged, both directions, and skips friends you never chatted with" do
    chat(@ana, 3, from: @ana) # started by them
    chat(@ana, 2, from: @me)
    chat(@rui, 4, from: @me)

    wrapped = Wrapped.new(@me)
    assert_equal [@ana, @rui], wrapped.friends.map(&:user)
    assert_equal @ana, wrapped.top.user
    assert_equal 5, wrapped.top.messages_total
    assert_equal [@rui], wrapped.runners_up.map(&:user)
  end

  test "counts this week's messages, shared challenges in both lists and when you became friends" do
    chat(@ana, 2, from: @ana)
    chat(@ana, 3, from: @me, at: 3.weeks.ago)
    Challenge.create!(contact: @me.contact_for!(@ana), status: "completed")
    Challenge.create!(contact: @ana.contact_for!(@me), status: "created")

    top = Wrapped.new(@me).top
    assert_equal 5, top.messages_total
    assert_equal 2, top.messages_this_week
    assert_equal 2, top.challenges_count
    assert_not_nil top.friends_since
  end

  test "people who aren't friends don't count, and nothing to wrap without chats" do
    assert_not Wrapped.new(@me).any?

    stranger = create_user("carl")
    chat(stranger, 10, from: stranger)
    assert_not Wrapped.new(@me).any?
  end

  test "keeps the top four" do
    carl = befriend(create_user("carl"))
    [[@ana, 5], [@rui, 4], [@eva, 3], [carl, 2]].each { |friend, n| chat(friend, n, from: friend) }
    chat(befriend(create_user("dora")), 1, from: @me)

    assert_equal [@ana, @rui, @eva, carl], Wrapped.new(@me).friends.map(&:user)
  end

  private

  def create_user(username)
    @phone_seq = @phone_seq.to_i + 1
    User.create!(email: "#{username}@example.com", password: "secret123", username: username,
                 phone_number: "+351 961 000 #{format('%03d', @phone_seq)}",
                 name: username.capitalize, last_name: "Test")
  end

  def befriend(user)
    @me.friend_request(user)
    user.accept_request(@me)
    user
  end

  def chat(friend, count, from:, at: Time.current)
    chat = Chat.between(@me, friend).first || Chat.create!(sender: from, recipient: from == @me ? friend : @me)
    count.times { chat.chat_messages.create!(user: from, body: "hi", created_at: at) }
  end
end
