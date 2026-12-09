class ChatMessage < ApplicationRecord
  # Max size per kind of file (phone videos are big; Cloudinary's free plan caps videos at 100 MB)
  MEDIA_LIMITS = { image: 10.megabytes, video: 50.megabytes, audio: 10.megabytes }.freeze

  # Posted automatically when someone starts a bonus challenge from the chat (ChallengesController#bonus).
  # Not a real reply, so the Memories page skips it.
  BONUS_ANNOUNCEMENT = "⚡ I just got a bonus challenge with you. Stay tuned!".freeze

  belongs_to :chat
  belongs_to :user
  has_one_attached :media # a photo, a video or a voice message

  # A message is text, a file, or both (a caption under a photo or video)
  validate :body_or_media
  validate :media_type_and_size, if: -> { media.attached? }
  validates :media_duration, numericality: { only_integer: true, in: 0..600 }, allow_nil: true

  # The most recent message of each of the given chats (PostgreSQL DISTINCT ON)
  scope :latest_per_chat, lambda { |chats|
    where(chat: chats).select("DISTINCT ON (chat_id) chat_messages.*").order(:chat_id, created_at: :desc)
                      .with_attached_media # the list shows "📷 Photo" / "🎥 Video" / "🎤 Voice message"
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

  # :image, :video, :audio, or nil (no file, or a type we don't accept)
  def media_kind
    return unless media.attached?
    # Voice notes recorded in the chat (recorder_controller.js names them voice-…) can look like videos
    return :audio if media.filename.to_s.start_with?("voice-") && (media.audio? || media.video?)

    %i[image video audio].find { |kind| media.public_send("#{kind}?") }
  end

  # Navbar 💬 counter, replaced live on whatever page `user` has open (layout: turbo_stream_from user, :nav).
  # A broadcast has no current_user, so the count is passed in.
  def self.broadcast_nav_badge(user)
    Turbo::StreamsChannel.broadcast_replace_to(
      [user, :nav], target: "nav-chats-badge", partial: "shared/nav_badge",
                    locals: { id: "nav-chats-badge", count: unread_for(user).count, label: "unread message" }
    )
  end

  private

  def broadcast_refreshes
    broadcast_refresh_to chat
    [chat.sender, chat.recipient].each { |participant| broadcast_refresh_to participant, :chats }
    self.class.broadcast_nav_badge(chat.other_user(user)) # the person who received it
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

  def body_or_media
    errors.add(:base, "Write something or send them something") if body.blank? && !media.attached?
  end

  def media_type_and_size
    kind = media_kind
    return errors.add(:media, "must be a photo, a video or a voice message") unless kind

    limit = MEDIA_LIMITS[kind]
    errors.add(:media, "is too big (max #{limit / 1.megabyte} MB)") if media.byte_size > limit
  end
end
