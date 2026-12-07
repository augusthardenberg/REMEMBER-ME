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
end
