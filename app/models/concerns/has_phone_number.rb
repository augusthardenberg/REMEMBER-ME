module HasPhoneNumber
  extend ActiveSupport::Concern

  included do
    validates :phone_number, allow_blank: true,
                             format: { with: /\A\+\d[\d\s\-()]{7,}\z/, message: "must start with + and the country code" }

    # Records whose number is exactly these digits, however it was typed ("+351 912..." == "351912...")
    scope :with_whatsapp_number, lambda { |digits|
      where("regexp_replace(#{table_name}.phone_number, '\\D', '', 'g') = ?", digits.to_s.gsub(/\D/, ""))
    }
  end

  # "+351 912 345 678" -> "351912345678"
  def whatsapp_number
    phone_number.to_s.gsub(/\D/, "").presence
  end

  def whatsapp_link
    "https://wa.me/#{whatsapp_number}" if whatsapp_number
  end
end
