require "test_helper"

class PagesControllerTest < ActionDispatch::IntegrationTest
  include Devise::Test::IntegrationHelpers

  def create_user(created_at:)
    User.create!(phone_number: "+351 960 000 005", email: "lea@example.com", password: "secret123", username: "lea",
                 name: "Lea", last_name: "Moreau", created_at: created_at)
  end

  def here_to_stay_levels(user)
    user.reload.badges.select { |b| b.name == "Here to Stay" }.map(&:level).sort
  end

  test "a brand-new member has no Here to Stay badge" do
    user = create_user(created_at: Time.current)
    sign_in user

    get root_path

    assert_response :success
    assert_empty here_to_stay_levels(user)
  end

  test "visiting home grants the week and month badges after 40 days, not the year" do
    user = create_user(created_at: 40.days.ago)
    sign_in user

    get root_path

    assert_equal [7, 30], here_to_stay_levels(user)
  end
end
