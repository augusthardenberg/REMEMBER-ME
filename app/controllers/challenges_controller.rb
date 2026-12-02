class ChallengesController < ApplicationController
  before_action :set_challenge, only: %i[show update]

  # Memories page
  def index
    @challenges = policy_scope(Challenge).includes(:contact).order(created_at: :desc)
    completed = current_user.challenges.completed
    @completed_count = completed.count
    @reconnected_count = completed.distinct.count(:contact_id)
  end

  def show
    @current_challenge = @challenge
  end

  def create
    authorize Challenge
    unless current_user.challenge_available?
      redirect_to root_path, alert: "You've had your challenge for today. Come back tomorrow!"
      return
    end

    contact = pick_contact
    if contact.nil?
      redirect_to new_contact_path, alert: "Add contacts first!"
      return
    end

    @challenge = Challenge.new(contact: contact, status: "created", **Challenge.random_idea_for(contact))
    if @challenge.save
      redirect_to challenge_path(@challenge)
    else
      redirect_to root_path, alert: "It was not possible to create the challenge."
    end
  end

  def update
    if @challenge.update(challenge_params)
      if @challenge.status == "completed"
        redirect_to root_path, notice: "Challenge completed! 🔥"
      else
        redirect_to challenge_path(@challenge)
      end
    else
      render :show, status: :unprocessable_entity
    end
  end

  private

  def set_challenge
    @challenge = policy_scope(Challenge).find(params[:id])
    authorize @challenge
  end

  def challenge_params
    params.require(:challenge).permit(:status)
  end

  def pick_contact
    pool = current_user.contacts.to_a.flat_map { |c| [c] * c.roulette_weight }
    pool.sample
  end
end
