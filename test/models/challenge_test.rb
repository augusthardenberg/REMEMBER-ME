require "test_helper"

class ChallengeTest < ActiveSupport::TestCase
  setup do
    user = User.create!(phone_number: "+351 960 000 002", email: "maria@example.com", password: "secret123", username: "maria", name: "Maria", last_name: "Cruz")
    @contact = user.contacts.create!(first_name: "Ana")
  end

  test "every idea uses an allowed way of contacting and the contact's name" do
    assert Challenge::IDEAS.any?, "config/challenges.yml has no ideas"
    Challenge::IDEAS.each do |idea|
      assert_includes Challenge::CATEGORIES.keys, idea[:category], idea[:text]
      assert_includes idea[:text], "%{name}", "missing %{name}: #{idea[:text]}"
    end
  end

  test "random idea is personalised with the contact's first name" do
    idea = Challenge.random_idea_for(@contact)
    assert_includes idea[:content], "Ana"
    assert_not_includes idea[:content], "%{name}"
    assert Challenge.new(contact: @contact, **idea).valid?
  end

  test "avoids ideas the contact already had" do
    (Challenge::IDEAS.size - 1).times do
      Challenge.create!(contact: @contact, **Challenge.random_idea_for(@contact))
    end
    assert_equal Challenge::IDEAS.size - 1, @contact.challenges.distinct.count(:content)

    last = Challenge.random_idea_for(@contact)
    assert_not_includes @contact.challenges.pluck(:content), last[:content]

    Challenge.create!(contact: @contact, **last)
    assert Challenge.random_idea_for(@contact), "falls back to repeats once every idea was used"
  end

  test "only allows call, message, voice message and video message" do
    assert_not Challenge.new(contact: @contact, category: "meet").valid?
    assert_equal "Voice message", Challenge.new(category: "voice_message").category_label
    assert_equal "fa-solid fa-video", Challenge.new(category: "video_message").category_icon
  end
end
