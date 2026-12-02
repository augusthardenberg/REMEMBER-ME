class PagesController < ApplicationController
  skip_before_action :authenticate_user!, only: [:home]
  # Pages don't use Pundit (see skip_pundit?); skipping here also avoids the `only: :index`
  # callback raising in test, where raise_on_missing_callback_actions is on
  skip_after_action :verify_authorized, :verify_policy_scoped, raise: false

  def home
    authenticate_user!
    @page = current_user # target object for merit's "Here to Stay" badge rules

    @current_challenge = current_user.challenges
                                     .includes(:contact)
                                     .where.not(status: "completed")
                                     .order(:created_at)
                                     .last
    completed = current_user.challenges.completed
    @completed_count = completed.count
    @reconnected_count = completed.distinct.count(:contact_id)
  end
end
