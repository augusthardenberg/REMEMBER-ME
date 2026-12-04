class Contact < ApplicationRecord
  include HasPhoneNumber

  # Favourite contacts are this many times more likely to be picked by the challenge roulette
  FAVOURITE_WEIGHT = 3

  belongs_to :asker, class_name: "User"
  belongs_to :receiver, class_name: "User", optional: true
  has_many :challenges, dependent: :destroy

  validates :first_name, presence: true
  # An app user is in your list at most once (a friend is a contact with a receiver)
  validates :receiver_id, uniqueness: { scope: :asker_id }, allow_nil: true

  # If someone on RememberMe has this number, link the contact to their account
  before_save :link_receiver, if: :will_save_change_to_phone_number?

  # Finds contacts whose saved number matches an incoming WhatsApp number.
  # Compares digits only, so "+351 912 345 678" matches "351912345678", and a number
  # saved without the country code ("912 345 678") still matches by its ending.
  scope :with_phone, ->(number) {
    digits = number.to_s.gsub(/\D/, "")
    saved = "regexp_replace(contacts.phone_number, '\\D', '', 'g')"
    where("length(#{saved}) >= 8 AND ? LIKE '%' || #{saved}", digits)
  }

  # Favourites first, then A–Z by name ignoring case and accents ("ana", "Léa", "Lucas").
  # Sorted in Ruby because the database collation (C) puts uppercase before lowercase and accents after z.
  def self.list_order(contacts)
    contacts.sort_by { |c| [c.favourite? ? 0 : 1, I18n.transliterate(c.full_name).downcase] }
  end

  def full_name
    [first_name, last_name].compact_blank.join(" ")
  end

  def roulette_weight
    favourite? ? FAVOURITE_WEIGHT : 1
  end

  private

  # Skipped if another contact in the list already points to that user, so you can still save a
  # second contact with the same number instead of hitting the uniqueness error
  def link_receiver
    user = whatsapp_number && User.with_whatsapp_number(whatsapp_number).where.not(id: asker_id).first
    already_linked = user && Contact.where(asker_id: asker_id, receiver: user).where.not(id: id).exists?
    self.receiver = already_linked ? nil : user
  end
end
