class Contact < ApplicationRecord
  # Favourite contacts are this many times more likely to be picked by the challenge roulette
  FAVOURITE_WEIGHT = 3

  belongs_to :asker, class_name: "User"
  belongs_to :receiver, class_name: "User", optional: true
  has_many :challenges, dependent: :destroy

  validates :first_name, presence: true

  def full_name
    [first_name, last_name].compact_blank.join(" ")
  end

  def roulette_weight
    favourite? ? FAVOURITE_WEIGHT : 1
  end
end
