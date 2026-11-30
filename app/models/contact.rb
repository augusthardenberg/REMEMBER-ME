class Contact < ApplicationRecord
  belongs_to :asker
  belongs_to :receiver, optional: true
  has_many :challenges
end
