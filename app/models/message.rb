class Message < ApplicationRecord
  belongs_to :user
  belongs_to :challenge
  has_one_attached :media # the photo, video or voice note of a WhatsApp media message

  # Max size we download per kind. Small enough to fetch and store within Heroku's 30 s request limit,
  # because the webhook does it straight away (Heroku runs no job worker)
  MEDIA_LIMITS = { "image" => 10.megabytes, "video" => 20.megabytes, "audio" => 10.megabytes }.freeze

  validates :phone_number, presence: true
  # Photos, videos and voice notes often come without a caption
  validates :content, presence: true, if: -> { kind == "text" }

  # When it was sent on WhatsApp; older rows saved before `sent_at` existed fall back to when we received it
  def sent_time
    sent_at || created_at
  end

  # :image, :video or :audio once the file is stored, like ChatMessage#media_kind; nil for text,
  # or when the download failed (then the page shows "📷 Photo" etc. instead)
  def media_kind
    kind.to_sym if MEDIA_LIMITS.key?(kind) && media.attached?
  end

  def photo?
    media_kind == :image
  end

  # Downloads the photo/video/voice note from WhatsApp and stores it (on Cloudinary in development/production).
  # `wa_media` is the webhook's `image`/`video`/`voice`/`audio` hash. Does nothing if it's already attached,
  # the file is too big, the download fails, or the file isn't the kind WhatsApp said it was.
  def attach_whatsapp_media(wa_media)
    return unless downloadable?(wa_media)

    file = Whatsapp.download_media(wa_media) or return
    content_type = file[:content_type].to_s.split(";").first.to_s.strip
    return unless content_type.start_with?("#{kind}/") && file[:io].size <= MEDIA_LIMITS[kind]

    media.attach(io: file[:io], filename: "whatsapp-#{wa_message_id}#{Rack::Mime::MIME_TYPES.invert[content_type]}",
                 content_type: content_type)
  rescue StandardError => e # e.g. Cloudinary down: keep the message (caption / "📷 Photo") rather than fail the webhook
    Rails.logger.error("[Whatsapp] could not store #{kind} for message #{id}: #{e.class}: #{e.message}")
  end

  # True when it was written from the user's own linked WhatsApp number, false when the friend wrote it
  def sent_by?(user)
    phone_number.to_s.gsub(/\D/, "") == user.whatsapp_number.to_s
  end

  private

  # A media message whose file we don't have yet, and that WhatsApp says isn't too big
  def downloadable?(wa_media)
    limit = MEDIA_LIMITS[kind]
    limit && wa_media.present? && !media.attached? && wa_media[:file_size].to_i <= limit
  end
end
