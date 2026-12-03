class ChatMessage < ApplicationRecord
  belongs_to :chat
  belongs_to :user
  validates :body, presence: true

  # The most recent message of each of the given chats (PostgreSQL DISTINCT ON)
  scope :latest_per_chat, lambda { |chats|
    where(chat: chats).select("DISTINCT ON (chat_id) chat_messages.*").order(:chat_id, created_at: :desc)
  }
end
