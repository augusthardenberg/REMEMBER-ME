class ChatMessage < ApplicationRecord
  belongs_to :chat
  belongs_to :user
  validates :body, presence: true

  # The most recent message of each of the given chats (PostgreSQL DISTINCT ON)
  scope :latest_per_chat, lambda { |chats|
    where(chat: chats).select("DISTINCT ON (chat_id) chat_messages.*").order(:chat_id, created_at: :desc)
  }

  # Live updates: open chat pages and both people's chat lists morph-refresh
  # (the sender's own tab ignores it, as it's already redirected after posting)
  after_create_commit :broadcast_refreshes

  private

  def broadcast_refreshes
    broadcast_refresh_to chat
    [chat.sender, chat.recipient].each { |participant| broadcast_refresh_to participant, :chats }
  end
end
