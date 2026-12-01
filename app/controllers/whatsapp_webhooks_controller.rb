class WhatsappWebhooksController < ApplicationController
  skip_before_action :verify_authenticity_token
  skip_before_action :authenticate_user!
  # No logged-in user here (Whapi calls us), so Pundit doesn't apply — the secret token protects it instead
  skip_after_action :verify_authorized, :verify_policy_scoped, raise: false
  before_action :verify_webhook_token

  def create
    Array(params[:messages]).each do |message|
      next if message[:from_me] || message[:source] == "api" # messages we sent ourselves
      next unless message[:type] == "text"
      next if message[:chat_id].to_s.end_with?("@g.us")      # ignore group chats

      body = message.dig(:text, :body).to_s.strip
      phone = message[:from].presence || message[:chat_id].to_s.split("@").first
      next if body.blank? || phone.blank?

      save_reply(phone, body)
    end

    head :ok
  end

  private

  def save_reply(phone, body)
    Contact.with_phone(phone).includes(:asker).find_each do |contact|
      challenge = contact.challenges.order(created_at: :desc).first
      next unless challenge

      Message.create!(user: contact.asker, challenge: challenge, phone_number: phone, content: body)
    end
  end

  def verify_webhook_token
    secret = ENV["WHAPI_WEBHOOK_SECRET"].to_s
    return if secret.present? && ActiveSupport::SecurityUtils.secure_compare(params[:token].to_s, secret)

    head :unauthorized
  end
end
