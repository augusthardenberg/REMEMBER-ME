require "test_helper"

class WhatsappWebhooksControllerTest < ActionDispatch::IntegrationTest
  SECRET = "test-secret"

  setup do
    @previous_secret = ENV["WHAPI_WEBHOOK_SECRET"]
    ENV["WHAPI_WEBHOOK_SECRET"] = SECRET

    @user = User.create!(phone_number: "+351 960 000 004", email: "maria@example.com", password: "secret123", username: "maria", name: "Maria", last_name: "Cruz")
    @contact = @user.contacts.create!(first_name: "Ana", phone_number: "+351 912 345 678")
    @challenge = @contact.challenges.create!(content: "Send Ana a message", status: "started")
  end

  teardown { ENV["WHAPI_WEBHOOK_SECRET"] = @previous_secret }

  test "saves a friend's reply on their latest challenge" do
    assert_difference -> { @user.messages.count }, 1 do
      post_webhook(text_message(from: "351912345678", body: "So good to hear from you!"))
    end
    assert_response :ok

    message = @user.messages.last
    assert_equal @challenge, message.challenge
    assert_equal "So good to hear from you!", message.content
  end

  test "matches a contact saved without the country code" do
    @contact.update!(phone_number: "912 345 678")
    assert_difference -> { Message.count }, 1 do
      post_webhook(text_message(from: "351912345678", body: "Hi!"))
    end
  end

  test "ignores unknown numbers, group chats, our own messages and non-text" do
    assert_no_difference -> { Message.count } do
      post_webhook(text_message(from: "447700900123", body: "Who's this?"))
      post_webhook(text_message(from: "351912345678", body: "Group", chat_id: "1203630@g.us"))
      post_webhook(text_message(from: "351912345678", body: "Sent by us", from_me: true))
      post_webhook(text_message(from: "351912345678", body: "", type: "image"))
    end
    assert_response :ok
  end

  test "rejects requests without the secret token" do
    post "/whatsapp/webhook/messages", params: text_message(from: "351912345678", body: "Hi"), as: :json
    assert_response :unauthorized
    assert_equal 0, Message.count
  end

  private

  def post_webhook(payload)
    post "/whatsapp/webhook/messages?token=#{SECRET}", params: payload, as: :json
  end

  def text_message(from:, body:, chat_id: "#{from}@s.whatsapp.net", type: "text", from_me: false)
    { messages: [{ id: SecureRandom.hex(8), from_me: from_me, type: type, chat_id: chat_id,
                   from: from, from_name: "Ana", source: "mobile", text: { body: body } }] }
  end
end
