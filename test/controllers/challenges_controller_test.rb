require "test_helper"

class ChallengesControllerTest < ActionDispatch::IntegrationTest
  include Devise::Test::IntegrationHelpers

  setup do
    @previous = ENV["UNLIMITED_CHALLENGES"]
    @user = User.create!(email: "maria@example.com", password: "secret123",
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
    assert_includes response.body, "All done for today"
  end

  test "unlimited challenges with UNLIMITED_CHALLENGES=true" do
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
end
