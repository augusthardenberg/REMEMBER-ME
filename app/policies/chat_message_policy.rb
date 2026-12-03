class ChatMessagePolicy < ApplicationPolicy
  # Only messages in chats the user is part of
  class Scope < ApplicationPolicy::Scope
    def resolve
      scope.where(chat: ChatPolicy::Scope.new(user, Chat).resolve)
    end
  end

  # You can only post as yourself, in a chat you're part of
  def create?
    record.user == user && record.chat.participant?(user)
  end
end
