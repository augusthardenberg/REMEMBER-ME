class UserPolicy < ApplicationPolicy
  # The record is the User whose public profile is shown. Visible to yourself, your friends
  # and people who sent you a friend request (so you can see who they are before accepting).
  def show?
    record == user || user.friends_with?(record) || user.requested_friends.exists?(record.id)
  end
end
