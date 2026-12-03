require "test_helper"

class ChallengeWhatsappJobTest < ActiveJob::TestCase
  setup do
    @user = User.create!(email: "maria@example.com", password: "secret123", username: "maria",
                         name: "Maria", last_name: "Cruz", phone_number: "+351 915 000 000")
    @contact = @user.contacts.create!(first_name: "Ana", phone_number: "+351 912 345 678")
    @sent = []
    sent = @sent
    @original = Whatsapp.method(:send_text)
    Whatsapp.define_singleton_method(:send_text) { |to, text| sent << { to: to, text: text } }
  end

  teardown do
    original = @original
    Whatsapp.define_singleton_method(:send_text) { |*args| original.call(*args) }
  end

  test "sends the challenge and a link to the friend's chat to the user" do
    challenge = @contact.challenges.create!(category: "message", content: "Send Ana three emojis", status: "created")
    ChallengeWhatsappJob.perform_now(challenge.id)

    assert_equal 1, @sent.size
    assert_equal "351915000000", @sent.first[:to]
    assert_includes @sent.first[:text], "Send Ana three emojis"
    assert_includes @sent.first[:text], "https://wa.me/351912345678"
  end

  test "includes the number to dial for call challenges" do
    challenge = @contact.challenges.create!(category: "call", content: "Call Ana", status: "created")
    ChallengeWhatsappJob.perform_now(challenge.id)
    assert_includes @sent.first[:text], "+351 912 345 678"
  end

  test "does nothing when the user has no WhatsApp number" do
    @user.update_column(:phone_number, nil) # an older account, created before the number was required
    challenge = @contact.challenges.create!(category: "message", content: "Hi", status: "created")
    ChallengeWhatsappJob.perform_now(challenge.id)
    assert_empty @sent
  end
end
