# Read-only public profile of another user (your own lives at /profile, see ProfilesController)
class UsersController < ApplicationController
  # No index action: drop the inherited index-scoped callbacks (they raise in test), keep the authorize check
  skip_after_action :verify_authorized, :verify_policy_scoped, raise: false
  after_action :verify_authorized

  def show
    @user = User.find(params[:id])
    authorize @user
    return redirect_to profile_path if @user == current_user

    # Not @streak: the header uses that for the signed-in user's own streak
    @user_streak = @user.calculate_streak
    @pending_request = !current_user.friends_with?(@user) # they sent you a request (UserPolicy): accept instead of chat
    completed = @user.challenges.completed
    @memories_count = completed.count
    @reconnected_count = completed.distinct.count(:contact_id)
    @back_path = url_from(request.referer) || friends_path # back to wherever you tapped the avatar
  end
end
