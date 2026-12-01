class PagesController < ApplicationController
  skip_before_action :authenticate_user!, only: [:home]

  def home
    return unless user_signed_in?

    @streak = calculate_streak
    @current_challenge = current_user.challenges.where.not(status: "completed").last
  end

  def profile
    @user = current_user
  end

  private

  def calculate_streak
    days = current_user.challenges
                       .where(status: "completed")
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
end
