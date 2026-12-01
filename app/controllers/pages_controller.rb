class PagesController < ApplicationController
  skip_before_action :authenticate_user!, only: [:home]

  def home
    authenticate_user!

    @streak = calculate_streak
    @current_challenge = current_user.challenges
                                     .includes(:contact)
                                     .where.not(status: "completed")
                                     .order(:created_at)
                                     .last
    completed = current_user.challenges.completed
    @completed_count = completed.count
    @reconnected_count = completed.distinct.count(:contact_id)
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
