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

  private

  def post_webhook(payload)
    post "/whatsapp/webhook/messages", params: payload, as: :json
  end

  def wa_message(body:, chat_id: "#{FRIEND}@s.whatsapp.net", type: "text", from_me: false, source: "mobile",
                 timestamp: Time.current.to_i)
    { messages: [{ id: SecureRandom.hex(8), from_me: from_me, type: type, chat_id: chat_id, timestamp: timestamp,
                   from: from_me ? APP_NUMBER : FRIEND, source: source, text: { body: body } }] }
  end
end
