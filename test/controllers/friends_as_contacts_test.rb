require "test_helper"

class FriendsAsContactsTest < ActionDispatch::IntegrationTest
  include Devise::Test::IntegrationHelpers

  setup do
    @maria = User.create!(phone_number: "+351 915 000 001", email: "maria@example.com", password: "secret123",
                          username: "maria", name: "Maria", last_name: "Cruz")
    @ana = User.create!(phone_number: "+351 912 345 678", email: "ana@example.com", password: "secret123",
                        username: "ana", name: "Ana", last_name: "Silva")
  end

  test "accepting a friend request adds each friend to the other's contacts" do
    @ana.friend_request(@maria)
    sign_in @maria

    patch accept_friend_path(@ana)

    assert_equal [@ana], @maria.contacts.map(&:receiver)
    assert_equal [@maria], @ana.contacts.map(&:receiver)
    assert_equal "Ana", @maria.contacts.first.first_name
  end

  test "removing a friend unfriends both ways and keeps the contact" do
    @ana.friend_request(@maria)
    @maria.accept_request(@ana)
    @maria.contact_for!(@ana)
    sign_in @maria

    get friends_path
    assert_select "form[action=?] button[data-turbo-confirm]", remove_friend_path(@ana)

    delete remove_friend_path(@ana)

    assert_redirected_to friends_path
    assert_not @maria.friends_with?(@ana)
    assert_not @ana.friends_with?(@maria)
    assert_equal [@ana], @maria.contacts.map(&:receiver)
  end

  test "accepting reuses a contact already linked by phone number" do
    saved = @maria.contacts.create!(first_name: "Aninha", phone_number: "+351 912 345 678")
    @ana.friend_request(@maria)
    sign_in @maria

    patch accept_friend_path(@ana)

    assert_equal [saved], @maria.contacts.reload.to_a
  end

  test "friends show on the contacts page with their username" do
    @maria.contact_for!(@ana)
    sign_in @maria

    get contacts_path

    assert_response :success
    assert_match "@ana", response.body
  end
end
