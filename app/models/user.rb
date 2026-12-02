class User < ApplicationRecord
  has_merit

  # Include default devise modules. Others available are:
  # :confirmable, :lockable, :timeoutable, :trackable and :omniauthable
  devise :database_authenticatable, :registerable,
         :recoverable, :rememberable, :validatable
  has_many :contacts, foreign_key: :asker_id, dependent: :destroy
  has_many :challenges, through: :contacts

  # Can the user spin the roulette for a new challenge right now?
  def challenge_available?
    Challenge.unlimited? || !challenges.where(created_at: Time.current.all_day).exists?
  end

  def calculate_streak
    days = challenges.where(status: "completed")
                     .pluck(:updated_at)
                     .map(&:to_date)
                     .uniq

    streak = 0
    day = Date.current
    day -= 1 unless days.include?(day)
    while days.include?(day)
      streak += 1
      day -= 1
    end
    streak
  end
  has_one_attached :photo
  has_many :messages, dependent: :destroy
end
