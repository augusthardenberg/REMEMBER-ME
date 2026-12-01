class User < ApplicationRecord
  # Include default devise modules. Others available are:
  # :confirmable, :lockable, :timeoutable, :trackable and :omniauthable
  devise :database_authenticatable, :registerable,
         :recoverable, :rememberable, :validatable
  has_many :contacts, foreign_key: :asker_id, dependent: :destroy
  has_many :challenges, through: :contacts
  has_one_attached :photo
  has_many :messages, dependent: :destroy
end
