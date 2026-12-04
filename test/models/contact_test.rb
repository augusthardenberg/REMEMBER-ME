require "test_helper"

class ContactTest < ActiveSupport::TestCase
  setup do
    @user = User.create!(phone_number: "+351 960 000 001", email: "maria@example.com", password: "secret123",
                         username: "maria", name: "Maria", last_name: "Cruz")
  end

  test "phone number must include the country code" do
    assert @user.contacts.build(first_name: "Ana", phone_number: "+351 912 345 678").valid?
    assert @user.contacts.build(first_name: "Ana", phone_number: nil).valid?
    assert_not @user.contacts.build(first_name: "Ana", phone_number: "912 345 678").valid?
  end

  test "lists favourites first, then alphabetically ignoring case and accents" do
    %w[orlando Pablo Léa Lucas ana].each { |name| @user.contacts.create!(first_name: name) }
    @user.contacts.create!(first_name: "Zoe", favourite: true)

    assert_equal %w[Zoe ana Léa Lucas orlando Pablo], Contact.list_order(@user.contacts).map(&:first_name)
  end

  test "builds the WhatsApp number and link from the phone number" do
    contact = @user.contacts.build(first_name: "Ana", phone_number: "+351 912-345 678")
    assert_equal "351912345678", contact.whatsapp_number
    assert_equal "https://wa.me/351912345678", contact.whatsapp_link

    assert_nil @user.contacts.build(first_name: "Bo").whatsapp_link
  end
end
