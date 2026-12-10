class WhatsappWebhooksController < ApplicationController
  skip_before_action :verify_authenticity_token
  skip_before_action :authenticate_user!, raise: false
  skip_after_action :verify_authorized, :verify_policy_scoped, raise: false

  KINDS = { "text" => "text", "image" => "image", "video" => "video", "voice" => "audio", "audio" => "audio" }.freeze

  # Health check: shows whether this server is set up to receive WhatsApp messages
  def show
    number = ENV.fetch("APP_WHATSAPP_NUMBER", nil)
    ready = number.present? && User.with_whatsapp_number(number).exists?
    render plain: ready ? "OK" : "Not ready: no user's phone number matches APP_WHATSAPP_NUMBER"
  end

  # Demo mode
  def create
    owner = User.with_whatsapp_number(ENV["APP_WHATSAPP_NUMBER"].to_s).first
    return head :ok unless owner

    (params[:messages] || []).each do |wa|
      next if wa[:source] == "api"                       # sent by the app itself (Whatsapp.send_text)
      next if wa[:chat_id].to_s.end_with?("@g.us")       # private chats only

      kind = KINDS[wa[:type]] or next                    # stickers, locations… ignored

      friend_number = wa[:chat_id].to_s.split("@").first # in a private chat, the chat id is the friend's number
      contact = owner.contacts.with_whatsapp_number(friend_number).first or next
      complete_open_challenges(owner, friend_number, sent_time(wa)) if wa[:from_me]
      challenge = contact.challenges.where(created_at: 2.days.ago..).order(created_at: :desc).first or next

      message = Message.find_or_create_by!(wa_message_id: wa[:id]) do |m|
        m.user = owner
        m.challenge = challenge
        m.kind = kind
        m.phone_number = wa[:from_me] ? ENV.fetch("APP_WHATSAPP_NUMBER", nil) : friend_number
        m.content = kind == "text" ? wa.dig(:text, :body) : wa.dig(wa[:type], :caption)
        m.sent_at = sent_time(wa)
      end
      # Photo / video / voice note, downloaded right away rather than in a job: Heroku runs no job worker
      # (see Procfile). The file is under the message's type: wa[:image], wa[:video], wa[:voice]…
      message.attach_whatsapp_media(wa[wa[:type]]) unless kind == "text"
    end

    head :ok
  end

  private

  # Writing to a friend on WhatsApp counts as doing any open challenge (daily or bonus) you have with them,
  # like chatting in the app does (MessagesController#complete_open_challenges). Only challenges that already
  # existed when the message was sent (give or take a minute: WhatsApp rounds to the second and phone clocks
  # drift), so an old message Whapi delivers late doesn't complete a new one.
  def complete_open_challenges(owner, friend_number, sent_at)
    open = owner.challenges.where.not(status: "completed").where(created_at: ..(sent_at + 1.minute))
                .merge(Contact.with_whatsapp_number(friend_number))
    return if open.none?

    open.find_each { |challenge| challenge.update!(status: "completed") }
    Turbo::StreamsChannel.broadcast_refresh_to(owner, :challenges) # an open home page shows it done right away
  end

  # When it was sent on WhatsApp (Unix seconds), or now if Whapi didn't say
  def sent_time(wa_message)
    wa_message[:timestamp].present? ? Time.zone.at(wa_message[:timestamp].to_i) : Time.current
  end
end
