require "test_helper"

# "Add from WhatsApp" lists the address book of the one phone connected to Whapi,
# so only the user who owns that number (APP_WHATSAPP_NUMBER) may see it.
class WhatsappContactsTest < ActionDispatch::IntegrationTest
  include Devise::Test::IntegrationHelpers

  setup do
    @previous_number = ENV["APP_WHATSAPP_NUMBER"]
    ENV["APP_WHATSAPP_NUMBER"] = "+351 960 000 004"

    @owner = User.create!(phone_number: "+351960000004", email: "owner@example.com", password: "secret123",
                          username: "owner", name: "Olga", last_name: "Owner")
    @other = User.create!(phone_number: "+351 912 345 678", email: "ana@example.com", password: "secret123",
                          username: "ana", name: "Ana", last_name: "Silva")
  end

  teardown { ENV["APP_WHATSAPP_NUMBER"] = @previous_number }

  test "the owner of the connected number sees and opens Add from WhatsApp" do
    sign_in @owner

    get contacts_path
    assert_select "a[href=?]", whatsapp_contacts_path

    get whatsapp_contacts_path
    assert_response :success
  end

  test "other users don't see the link and can't open the page" do
    sign_in @other

    get contacts_path
    assert_select "a[href=?]", whatsapp_contacts_path, count: 0
    assert_select "a[href=?]", new_contact_path

    get whatsapp_contacts_path
    assert_redirected_to root_path
  end

  test "nobody gets it when APP_WHATSAPP_NUMBER isn't set" do
    ENV.delete("APP_WHATSAPP_NUMBER")
    sign_in @owner

    get contacts_path
    assert_select "a[href=?]", whatsapp_contacts_path, count: 0
  end
end
