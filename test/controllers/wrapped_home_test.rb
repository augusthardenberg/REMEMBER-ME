require "test_helper"

# Home "Wrapped": your most messaged friend behind a tear-open card, then quotes and a coverflow
class WrappedHomeTest < ActionDispatch::IntegrationTest
  include Devise::Test::IntegrationHelpers

  setup do
    @me = User.create!(email: "maria@example.com", password: "secret123", username: "maria",
                       phone_number: "+351 962 000 001", name: "Maria", last_name: "Test")
    sign_in @me
  end

  test "no Wrapped until you've chatted with a friend" do
    get root_path
    assert_response :success
    assert_select "#rm-wrapped", 0
  end

  test "shows your most messaged friend, the quotes and the next favourites" do
    ana = friend("ana", messages: 6)
    friend("rui", messages: 3)
    friend("eva", messages: 1)

    get root_path

    assert_select "#rm-wrapped" do
      assert_select ".rm-wrapped__name", "Ana Test"
      assert_select ".rm-wrapped__username", "@ana"
      assert_select ".rm-wrapped__paper[data-action=?]", "wrapped#tap"
      assert_select ".rm-wrapped__more[hidden]"
      assert_select ".rm-quote", 3
      assert_select ".rm-quote", text: /6 messages/
      assert_select "form[action=?] input[name=recipient_id][value=?]", chats_path, ana.id.to_s
      assert_select ".rm-runner", 2
      assert_select ".rm-runner__rank", text: "#2"
    end
  end

  private

  def friend(username, messages:)
    @phone_seq = @phone_seq.to_i + 1
    user = User.create!(email: "#{username}@example.com", password: "secret123", username: username,
                        phone_number: "+351 962 100 #{format('%03d', @phone_seq)}",
                        name: username.capitalize, last_name: "Test")
    @me.friend_request(user)
    user.accept_request(@me)
    chat = Chat.create!(sender: @me, recipient: user)
    messages.times { chat.chat_messages.create!(user: user, body: "hey") }
    user
  end
end
