# Completes challenges from outside the app (WhatsApp) with everything the "Mark as done" button does
# (ChallengesController#update):
# - status "completed", so the streak and the Memories stats go up
# - badges: merit only grants them on the "challenges#update" action, so we record that same action
# - the "Challenge completed! 🔥" toast and the streak animation: there's no browser session here, so they're
#   saved on the user and shown on their next page (ApplicationController#show_pending_celebration).
#   An open page is refreshed right away, so it shows them live.
class ChallengeCompletion
  def initialize(user, challenges)
    @user = user
    @challenges = challenges.to_a.reject(&:completed?)
  end

  # Returns the challenges it completed
  def call
    return [] if @challenges.empty?

    streak_before = @user.calculate_streak
    @challenges.each do |challenge|
      challenge.update!(status: "completed")
      record_merit_action(challenge)
    end
    Merit::Action.check_unprocessed

    celebrate(streak_up: @user.calculate_streak > streak_before)
    @challenges
  end

  private

  # The same row merit's controller hook writes after ChallengesController#update
  def record_merit_action(challenge)
    Merit::Action.create!(user_id: @user.id, action_method: "update", target_model: "challenges",
                          target_id: challenge.id, target_data: challenge.to_yaml)
  end

  def celebrate(streak_up:)
    notice = @challenges.all?(&:bonus?) ? "Bonus challenge done! ⚡" : "Challenge completed! 🔥"
    @user.update_columns(pending_notice: notice, pending_streak_up: @user.pending_streak_up || streak_up)
    # Every page listens on this stream (layout), so whatever the user has open reloads and shows it
    Turbo::StreamsChannel.broadcast_refresh_to(@user, :nav)
  end
end
