require "test_helper"

class UserTest < ActiveSupport::TestCase
  def build_user(attrs = {})
    User.new({ email: "#{SecureRandom.hex(4)}@example.com", password: "secret123", username: "u#{SecureRandom.hex(3)}",
               name: "Maria", last_name: "Cruz", phone_number: "+351 915 000 000" }.merge(attrs))
  end

  test "a WhatsApp number is required to sign up" do
    assert_not build_user(phone_number: nil).valid?
    assert build_user.valid?
  end

  test "the same number can't be used by two accounts, however it's typed" do
    build_user(phone_number: "+351 915 000 000").save!
    user = build_user(phone_number: "+351915000000")
    assert_not user.valid?
    assert_includes user.errors[:phone_number], "is already used by another account"
  end

  test "signing up links everyone's contacts that have this number" do
    maria = build_user(phone_number: "+351 915 000 000").tap(&:save!)
    ana_contact = maria.contacts.create!(first_name: "Ana", phone_number: "+351 912 345 678")
    assert_nil ana_contact.receiver

    ana = build_user(phone_number: "+351912345678").tap(&:save!)
    assert_equal ana, ana_contact.reload.receiver
  end

  test "adding a contact whose number belongs to a user links it" do
    ana = build_user(phone_number: "+351 912 345 678").tap(&:save!)
    maria = build_user(phone_number: "+351 915 111 111").tap(&:save!)
    contact = maria.contacts.create!(first_name: "Ana", phone_number: "+351 912-345-678")
    assert_equal ana, contact.receiver
  end

  test "changing your number moves the links" do
    ana = build_user(phone_number: "+351 912 345 678").tap(&:save!)
    maria = build_user(phone_number: "+351 915 111 111").tap(&:save!)
    old_contact = maria.contacts.create!(first_name: "Ana", phone_number: "+351 912 345 678")
    new_contact = maria.contacts.create!(first_name: "Ana new", phone_number: "+44 7700 900123")

    ana.update!(phone_number: "+44 7700 900 123")
    assert_nil old_contact.reload.receiver
    assert_equal ana, new_contact.reload.receiver
  end
end
