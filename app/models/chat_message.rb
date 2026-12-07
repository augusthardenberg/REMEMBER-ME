class ChatMessage < ApplicationRecord
  belongs_to :chat
  belongs_to :user
  has_one_attached :photo
  # A message is text, a photo, or both
  validate :body_or_photo
  validate :photo_is_an_image, if: -> { photo.attached? }

  # The most recent message of each of the given chats (PostgreSQL DISTINCT ON)
  scope :latest_per_chat, lambda { |chats|
    where(chat: chats).select("DISTINCT ON (chat_id) chat_messages.*").order(:chat_id, created_at: :desc)
                      .with_attached_photo # the list shows "📷 Photo" for photo-only messages
  }

  # Messages other people sent to `user` that `user` hasn't opened yet
  scope :unread_for, lambda { |user|
    where(chat: user.chats, read_at: nil).where.not(user: user)
  }

  # Live updates: open chat pages and both people's chat lists morph-refresh
  # (the sender's own tab ignores it, as it's already redirected after posting)
  after_create_commit :broadcast_refreshes
  # Push notification to the other person's browsers/phones
  after_create_commit :notify_recipient

  private

  def broadcast_refreshes
    broadcast_refresh_to chat
    [chat.sender, chat.recipient].each { |participant| broadcast_refresh_to participant, :chats }
  end

  def notify_recipient
    return unless PushSubscription.enabled?

    recipient = chat.other_user(user)
    sender_name = user.name.presence || user.username.to_s
    path = Rails.application.routes.url_helpers.chat_path(chat)

    recipient.push_subscriptions.each do |subscription|
      subscription.push(title: sender_name, body: body.presence || "📷 Photo", path:)
    end
  end

  def body_or_photo
    errors.add(:base, "Write something or send them a photo") if body.blank? && !photo.attached?
  end

  def photo_is_an_image
    errors.add(:photo, "must be an image") unless photo.content_type.to_s.start_with?("image/")
    errors.add(:photo, "is too big (max 10 MB)") if photo.byte_size > 10.megabytes
  end
end
