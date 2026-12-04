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

  test "contact_for! creates the friend's contact once and then reuses it" do
    ana = build_user(name: "Ana", last_name: "Silva", phone_number: "+351 912 345 678").tap(&:save!)
    maria = build_user(phone_number: "+351 915 111 111").tap(&:save!)

    contact = maria.contact_for!(ana)
    assert_equal [ana, "Ana", "Silva"], [contact.receiver, contact.first_name, contact.last_name]
    assert_equal contact, maria.contact_for!(ana)
    assert_equal 1, maria.contacts.count
  end

  test "a number saved twice links only one contact" do
    maria = build_user(phone_number: "+351 915 111 111").tap(&:save!)
    first = maria.contacts.create!(first_name: "Ana", phone_number: "+351 912 345 678")
    second = maria.contacts.create!(first_name: "Ana work", phone_number: "+351 912-345-678")

    ana = build_user(phone_number: "+351 912 345 678").tap(&:save!)
    assert_equal ana, first.reload.receiver
    assert_nil second.reload.receiver

    # Saving yet another contact with that number doesn't fail, it just isn't linked
    third = maria.contacts.create!(first_name: "Ana again", phone_number: "+351 912 345 678")
    assert_nil third.receiver
  end
end
