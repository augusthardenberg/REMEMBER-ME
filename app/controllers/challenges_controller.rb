class ChallengesController < ApplicationController
  before_action :set_challenge, only: %i[show update discover]

  # Memories page
  def index
    @challenges = policy_scope(Challenge)
                  .includes({ messages: { media_attachment: :blob } },
                            contact: { receiver: { photo_attachment: :blob } })
                  .order(created_at: :desc)
    @replies = MemoryReplies.new(current_user, @challenges).to_h
    completed = current_user.challenges.completed
    @completed_count = completed.count
    @reconnected_count = completed.distinct.count(:contact_id)
  end

  def show
    @current_challenge = @challenge
    @friend_chat = friend_chat_for(@challenge)
  end

  def create
    authorize Challenge
    unless current_user.challenge_available?
      redirect_to root_path, alert: "You've had your challenge for today. Come back tomorrow!"
      return
    end

    contact = current_user.random_contact
    if contact.nil?
      redirect_to new_contact_path, alert: "Add contacts first!"
      return
    end

    @challenge = Challenge.new(contact: contact, status: "created", **Challenge.random_idea_for(contact),
                               discovered: nil)
    if @challenge.save
      redirect_to challenge_path(@challenge)
    else
      redirect_to root_path, alert: "It was not possible to create the challenge."
    end
  end

  # Home carousel: a bonus challenge with an app friend. Not limited to one per day and doesn't
  # replace the daily challenge.
  def bonus
    authorize Challenge, :create?
    friend = current_user.friends.find(params[:friend_id])
    contact = current_user.contact_for!(friend)
    challenge = contact.challenges.where(bonus: true).where.not(status: "completed").last
    unless challenge
      challenge = Challenge.create!(contact: contact, status: "created", bonus: true,
                                    **Challenge.random_idea_for(contact))
      announce_in_chat(friend) if params[:from] == "chat"
    end
    redirect_to challenge_path(challenge)
  end

  def update
    if @challenge.update(challenge_params)
      if @challenge.status == "completed"
        # @streak was set before the update (ApplicationController#set_streak).
        # If it grew, the header plays the streak animation on the next page.
        flash[:streak_up] = true if current_user.calculate_streak > @streak.to_i
        if (chat = friend_chat_for(@challenge))
          redirect_to chat_path(chat), notice: "Bonus challenge done! ⚡"
        else
          redirect_to root_path, notice: @challenge.bonus? ? "Bonus challenge done! ⚡" : "Challenge completed! 🔥"
        end
      else
        redirect_to challenge_path(@challenge)
      end
    else
      render :show, status: :unprocessable_entity
    end
  end

  # Called from JS when the name is revealed (home) or the card is scratched (show), so it stays
  # revealed when the user comes back to it
  def discover
    @challenge.discover!(params[:step])
    head :no_content
  end

  private

  def set_challenge
    @challenge = policy_scope(Challenge).find(params[:id])
    authorize @challenge
  end

  def challenge_params
    params.require(:challenge).permit(:status)
  end

  # Your in-app chat with the friend of a bonus challenge (nil for daily challenges or non-app contacts)
  def friend_chat_for(challenge)
    friend = challenge.contact.receiver
    return unless challenge.bonus? && friend

    Chat.between(current_user, friend).first
  end

  # Bonus challenge started from the chat: let the friend know there (they see it live)
  def announce_in_chat(friend)
    chat = Chat.between(current_user, friend).first or return
    chat.chat_messages.create!(user: current_user, body: ChatMessage::BONUS_ANNOUNCEMENT)
  end
end
