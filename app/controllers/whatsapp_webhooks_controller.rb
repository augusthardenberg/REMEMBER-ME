class WhatsappWebhooksController < ApplicationController
  skip_before_action :verify_authenticity_token
  skip_before_action :authenticate_user!, raise: false

  def create
    (params[:messages] || []).each do |message|
      next if message[:source] == "api"
      next unless message[:type] == "text"
      next unless message[:chat_id].to_s.end_with?("@g.us") # groups only, no private chats

      whatsapp_name = message[:from_name]

      Message.create!(
        wa_chat_id: message[:chat_id], # the group id, ends with @g.us
        user: User.find_by(name: whatsapp_name) || User.first,
        content: message.dig(:text, :body),
        challenge: Challenge.first,
        phone_number: message[:from] || ""
      )

      caption = <<~TEXT
        *🤖 Hi, I'm the bot!*

        Here's what I can do:
        - `/bot` say hello
        - `/bot weather` get the forecast

        > _Made with Rails by Le Wagon students_
      TEXT

      next unless message.dig(:text, :body).to_s.start_with?("/bot")

      Whatsapp.send_text(message[:chat_id], "Hi, I'm the bot 👋")
      Whatsapp.send_text(message[:chat_id], "*Hi*, I'm _stylish_ 👋")
      Whatsapp.send_image(
        message[:chat_id],
        "https://images.unsplash.com/photo-1485827404703-89b55fcc595e?w=800",
        caption
      )
    end

    head :ok
  end
end
