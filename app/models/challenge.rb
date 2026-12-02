class Challenge < ApplicationRecord
  belongs_to :contact
  has_many :messages, dependent: :destroy

  # Tell the user's open pages to refresh when a challenge is created (e.g. by the rake task)
  after_create_commit -> { broadcast_refresh_to contact.asker, :challenges }
  enum :status, {created: "created", started: "started", completed: "completed"}

  STATUS_LABELS = { "created" => "Not started", "started" => "In progress", "completed" => "Completed" }.freeze

  # Icon (Font Awesome) for each way of getting in touch, matched loosely on the category name
  CATEGORY_ICONS = {
    /whats/i => "fa-brands fa-whatsapp",
    /video|facetime/i => "fa-solid fa-video",
    /voice|audio/i => "fa-solid fa-microphone",
    /call|phone/i => "fa-solid fa-phone",
    /mail|letter/i => "fa-solid fa-envelope",
    /meet|coffee|lunch|dinner|person|visit/i => "fa-solid fa-mug-hot",
    /message|text|sms|chat/i => "fa-solid fa-comment"
  }.freeze

  def status_label
    STATUS_LABELS.fetch(status.to_s, status.to_s.humanize)
  end

  def category_icon
    CATEGORY_ICONS.find { |pattern, _| category.to_s.match?(pattern) }&.last || "fa-solid fa-hand-holding-heart"
  end
end
