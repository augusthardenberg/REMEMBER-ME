class Message < ApplicationRecord
  belongs_to :user
  belongs_to :challenge
  has_one_attached :media # the photo, for WhatsApp image messages

  PHOTO_LIMIT = 10.megabytes

  validates :phone_number, presence: true
  # Photos, videos and voice notes often come without a caption
  validates :content, presence: true, if: -> { kind == "text" }

  # When it was sent on WhatsApp; older rows saved before `sent_at` existed fall back to when we received it
  def sent_time
    sent_at || created_at
  end

  def photo?
    kind == "image" && media.attached?
  end

  # Downloads the photo from WhatsApp and stores it (on Cloudinary in development/production).
  # `wa_image` is the webhook's `image` hash. Does nothing if it's already attached, the download
  # fails, or the file isn't a reasonably sized image.
  def attach_whatsapp_photo(wa_image)
    return if kind != "image" || media.attached?

    file = Whatsapp.download_media(wa_image) or return
    return unless file[:content_type].to_s.start_with?("image/") && file[:io].size <= PHOTO_LIMIT

    extension = Rack::Mime::MIME_TYPES.invert[file[:content_type]] || ".jpg"
    media.attach(io: file[:io], filename: "whatsapp-#{wa_message_id}#{extension}", content_type: file[:content_type])
  rescue StandardError => e # e.g. Cloudinary down: keep the message (caption / "📷 Photo") rather than fail the webhook
    Rails.logger.error("[Whatsapp] could not store photo for message #{id}: #{e.class}: #{e.message}")
  end

  # True when it was written from the user's own linked WhatsApp number, false when the friend wrote it
  def sent_by?(user)
    phone_number.to_s.gsub(/\D/, "") == user.whatsapp_number.to_s
  end
end
