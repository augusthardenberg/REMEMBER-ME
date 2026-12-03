class Contact < ApplicationRecord
  include HasPhoneNumber

  # Favourite contacts are this many times more likely to be picked by the challenge roulette
  FAVOURITE_WEIGHT = 3

  belongs_to :asker, class_name: "User"
  belongs_to :receiver, class_name: "User", optional: true
  has_many :challenges, dependent: :destroy

  validates :first_name, presence: true

  # Finds contacts whose saved number matches an incoming WhatsApp number.
  # Compares digits only, so "+351 912 345 678" matches "351912345678", and a number
  # saved without the country code ("912 345 678") still matches by its ending.
  scope :with_phone, ->(number) {
    digits = number.to_s.gsub(/\D/, "")
    saved = "regexp_replace(contacts.phone_number, '\\D', '', 'g')"
    where("length(#{saved}) >= 8 AND ? LIKE '%' || #{saved}", digits)
  }

  def full_name
    [first_name, last_name].compact_blank.join(" ")
  end

  def roulette_weight
    favourite? ? FAVOURITE_WEIGHT : 1
  end
end
