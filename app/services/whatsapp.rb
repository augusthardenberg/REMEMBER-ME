require "net/http"

# Thin client for the Whapi API (https://whapi.cloud), sending from the app's connected WhatsApp number.
# Never raises: if Whapi is slow, down or not configured, it logs and returns nil so callers
# (like the challenge roulette) keep working.
class Whatsapp
  BASE_URL = "https://gate.whapi.cloud"
  OPEN_TIMEOUT = 5   # seconds to connect
  READ_TIMEOUT = 10  # seconds to wait for a response

  def self.send_text(chat_id, text)
    post("/messages/text", { to: chat_id, body: text })
  end

  def self.send_image(chat_id, image_url, caption = nil)
    post("/messages/image", { to: chat_id, media: image_url, caption: caption })
  end

  def self.create_group(name, phone_numbers)
    post("/groups", { subject: name, participants: phone_numbers })
  end

  def self.contacts(count: 100)
    response = get("/contacts", count: count)
    response ? response["contacts"].to_a : []
  end

  def self.get(path, params = {})
    return unless configured?

    uri = URI(BASE_URL + path)
    uri.query = URI.encode_www_form(params)
    response = Net::HTTP.start(uri.host, uri.port, use_ssl: true, open_timeout: OPEN_TIMEOUT,
                                                   read_timeout: READ_TIMEOUT) do |http|
      http.request(Net::HTTP::Get.new(uri, "Authorization" => "Bearer #{ENV.fetch('WHAPI_TOKEN')}"))
    end
    unless response.is_a?(Net::HTTPSuccess)
      return Rails.logger.error("[Whatsapp] #{path} failed: #{response.code}") && nil
    end

    JSON.parse(response.body)
  rescue StandardError => e
    Rails.logger.error("[Whatsapp] #{path} error: #{e.message}")
    nil
  end

  def self.configured?
    ENV["WHAPI_TOKEN"].present?
  end

  def self.post(path, body)
    return unless configured?

    uri = URI(BASE_URL + path)
    response = Net::HTTP.start(uri.host, uri.port, use_ssl: true,
                                                   open_timeout: OPEN_TIMEOUT, read_timeout: READ_TIMEOUT) do |http|
      request = Net::HTTP::Post.new(uri, "Content-Type" => "application/json",
                                         "Authorization" => "Bearer #{ENV.fetch('WHAPI_TOKEN')}")
      request.body = body.to_json
      http.request(request)
    end

    unless response.is_a?(Net::HTTPSuccess)
      Rails.logger.error("[Whatsapp] #{path} failed: #{response.code} #{response.body}")
      return
    end

    JSON.parse(response.body)
  rescue StandardError => e
    Rails.logger.error("[Whatsapp] #{path} error: #{e.class}: #{e.message}")
    nil
  end
end
