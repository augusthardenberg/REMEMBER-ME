class Message < ApplicationRecord
  belongs_to :user
  belongs_to :challenge

  validates :phone_number, presence: true
  validates :content, presence: true
end
