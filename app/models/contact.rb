class Contact < ApplicationRecord
  belongs_to :asker, class_name: "User"
  belongs_to :receiver, class_name: "User", optional: true
  has_many :challenges, dependent: :destroy
end
