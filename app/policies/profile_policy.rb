class ProfilePolicy < ApplicationPolicy
  # The record is a User (the profile owner). A user may only see/edit their own profile.
  def show?
    owner?
  end

  def update?
    owner?
  end
  # edit? delegates to update? (see ApplicationPolicy)

  private

  def owner?
    record == user
  end
end
