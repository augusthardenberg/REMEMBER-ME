class ChatPolicy < ApplicationPolicy
  # Only chats the user is part of
  class Scope < ApplicationPolicy::Scope
    def resolve
      scope.where(sender: user).or(scope.where(recipient: user))
    end
  end

  def show?
    record.participant?(user)
  end

  def create?
    record.participant?(user)
  end
end
