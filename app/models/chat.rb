class Chat < ApplicationRecord
  belongs_to :sender,    class_name: "User"
  belongs_to :recipient, class_name: "User"
  has_many :chat_messages, dependent: :destroy

  # The chat between two users, whichever of them started it
  scope :between, lambda { |user, other|
    where(sender: user, recipient: other).or(where(sender: other, recipient: user))
  }

  # The existing chat between the two users, or a new one started by `user`
  def self.find_or_start!(user, other)
    between(user, other).first || create!(sender: user, recipient: other)
  end

  def participant?(user)
    user.present? && (sender_id == user.id || recipient_id == user.id)
  end

  # The other person in the chat, seen from `user`
  def other_user(user)
    sender_id == user.id ? recipient : sender
  end
end
