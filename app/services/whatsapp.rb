require "net/http"

class Whatsapp
  BASE_URL = "https://gate.whapi.cloud"

  def self.send_text(chat_id, text)
    post("/messages/text", { to: chat_id, body: text })
  end

  def self.send_image(chat_id, image_url, caption = nil)
    post("/messages/image", { to: chat_id, media: image_url, caption: caption })
  end

  def self.create_group(name, phone_numbers)
    post("/groups", { subject: name, participants: phone_numbers })
  end

  def self.post(path, body)
    response = Net::HTTP.post(
      URI(BASE_URL + path),
      body.to_json,
      "Content-Type" => "application/json",
      "Authorization" => "Bearer #{ENV.fetch('WHAPI_TOKEN', nil)}"
    )
    JSON.parse(response.body)
  end
end
