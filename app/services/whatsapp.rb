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

  # Where Whapi sends incoming messages (WhatsappWebhooksController). Run by `bin/rails whatsapp:webhook`.
  def self.update_webhook(url)
    request_json(Net::HTTP::Patch, "/settings",
                 { webhooks: [{ url: url, mode: "body", events: [{ type: "messages", method: "post" }] }] })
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

  # Downloads a photo/video/voice note a webhook told us about. `media` is the webhook's
  # `image`/`video`/… hash: Whapi gives a direct `link` when auto-download is on, otherwise we fetch
  # GET /media/:id. Returns { io:, content_type: } or nil.
  def self.download_media(media)
    return unless configured? && media

    response = fetch(media[:link].present? ? URI(media[:link]) : URI("#{BASE_URL}/media/#{media[:id]}"))
    unless response.is_a?(Net::HTTPSuccess)
      return Rails.logger.error("[Whatsapp] media #{media[:id]} failed: #{response.code}") && nil
    end

    { io: StringIO.new(response.body), content_type: response.content_type.presence || media[:mime_type] }
  rescue StandardError => e
    Rails.logger.error("[Whatsapp] media #{media&.dig(:id)} error: #{e.class}: #{e.message}")
    nil
  end

  # GET a file; the token is only sent to Whapi itself, never to a `link` on another host
  def self.fetch(uri)
    headers = uri.host == URI(BASE_URL).host ? { "Authorization" => "Bearer #{ENV.fetch('WHAPI_TOKEN')}" } : {}
    Net::HTTP.start(uri.host, uri.port, use_ssl: uri.scheme == "https", open_timeout: OPEN_TIMEOUT,
                                        read_timeout: READ_TIMEOUT) do |http|
      http.request(Net::HTTP::Get.new(uri, headers))
    end
  end

  def self.configured?
    ENV["WHAPI_TOKEN"].present?
  end

  def self.post(path, body)
    request_json(Net::HTTP::Post, path, body)
  end

  def self.request_json(method, path, body)
    return unless configured?

    uri = URI(BASE_URL + path)
    response = Net::HTTP.start(uri.host, uri.port, use_ssl: true,
                                                   open_timeout: OPEN_TIMEOUT, read_timeout: READ_TIMEOUT) do |http|
      request = method.new(uri, "Content-Type" => "application/json",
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
