class ChallengeWhatsappJob < ApplicationJob
  def perform(challenge_id)
    challenge = Challenge.find_by(id: challenge_id) or return
    user = challenge.contact.asker
    contact = challenge.contact
    return unless user.whatsapp_number

    text = +"🎲 *Today's RememberMe challenge*\n\n#{challenge.content}"
    text << "\n\nOpen your chat with #{contact.first_name} 👉 #{contact.whatsapp_link}" if contact.whatsapp_link
    text << "\n\nCall #{contact.first_name}: #{contact.phone_number}" if challenge.category == "call"

    Whatsapp.send_text(user.whatsapp_number, text)
  end
end
