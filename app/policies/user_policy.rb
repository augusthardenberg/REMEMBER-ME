class UserPolicy < ApplicationPolicy
  # The record is the User whose public profile is shown. Visible to yourself and your friends.
  def show?
    record == user || user.friends_with?(record)
  end
end
