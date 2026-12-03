module HasPhoneNumber
  extend ActiveSupport::Concern

  included do
    validates :phone_number, allow_blank: true,
                             format: { with: /\A\+\d[\d\s\-()]{7,}\z/, message: "must start with + and the country code" }
  end

  # "+351 912 345 678" -> "351912345678"
  def whatsapp_number
    phone_number.to_s.gsub(/\D/, "").presence
  end

  def whatsapp_link
    "https://wa.me/#{whatsapp_number}" if whatsapp_number
  end
end
