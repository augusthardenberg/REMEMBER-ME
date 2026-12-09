class Message < ApplicationRecord
  belongs_to :user
  belongs_to :challenge

  validates :phone_number, presence: true
  # Photos, videos and voice notes often come without a caption
  validates :content, presence: true, if: -> { kind == "text" }

  # When it was sent on WhatsApp; older rows saved before `sent_at` existed fall back to when we received it
  def sent_time
    sent_at || created_at
  end

  # True when it was written from the user's own linked WhatsApp number, false when the friend wrote it
  def sent_by?(user)
    phone_number.to_s.gsub(/\D/, "") == user.whatsapp_number.to_s
  end
end
