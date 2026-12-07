class PushSubscription < ApplicationRecord
  belongs_to :user

  validates :endpoint, :p256dh, :auth, presence: true

  # VAPID keys identify this app to the browsers' push services. Read from ENV first (handy on
  # Heroku), then from credentials (vapid.public_key / vapid.private_key).
  def self.vapid_public_key
    ENV["VAPID_PUBLIC_KEY"].presence || Rails.application.credentials.dig(:vapid, :public_key)
  end

  def self.vapid_private_key
    ENV["VAPID_PRIVATE_KEY"].presence || Rails.application.credentials.dig(:vapid, :private_key)
  end

  def self.vapid
    { subject: ENV.fetch("VAPID_SUBJECT", "mailto:admin@example.com"),
      public_key: vapid_public_key, private_key: vapid_private_key }
  end

  def self.enabled?
    vapid_public_key.present? && vapid_private_key.present?
  end

  # Shows a notification on this browser. The payload matches what app/views/pwa/service-worker.js
  # expects ({ title, options }); tapping the notification opens `path`.
  def push(title:, body:, path: "/")
    WebPush.payload_send(
      message: { title:, options: { body:, icon: "/icon.png", data: { path: } } }.to_json,
      endpoint:, p256dh:, auth:,
      vapid: self.class.vapid
    )
  rescue WebPush::ExpiredSubscription, WebPush::InvalidSubscription
    destroy # the browser unsubscribed: forget it
  end
end
