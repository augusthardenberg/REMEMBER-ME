class PagesController < ApplicationController
  skip_before_action :authenticate_user!, only: [:home]
  # Pages don't use Pundit (see skip_pundit?); skipping here also avoids the `only: :index`
  # callback raising in test, where raise_on_missing_callback_actions is on
  skip_after_action :verify_authorized, :verify_policy_scoped, raise: false

  def home
    authenticate_user!
    @page = current_user # target object for merit's "Here to Stay" badge rules

    @current_challenge = current_user.challenges.daily
                                     .includes(contact: { receiver: { photo_attachment: :blob } })
                                     .where.not(status: "completed")
                                     .order(:created_at)
                                     .last
    completed = current_user.challenges.completed
    @completed_count = completed.count
    @reconnected_count = completed.distinct.count(:contact_id)
    @reconnects = daily_done? ? current_user.reconnect_suggestions : []
    @wrapped = Wrapped.new(current_user)
    @incoming_messages_count = incoming_messages_count
  end

  # Friends in the app (has_friendship): current_user.friends, .pending_friends, .requested_friends
  def friends
    @friends = current_user.friends
    @requests = current_user.requested_friends # people who sent me a request
    return unless params[:query].present?

    # Show 5 results, "Load more" adds 5 each time. Friends are excluded here (not in the view)
    # so every page really shows @limit people.
    @limit = params.fetch(:limit, 5).to_i.clamp(5, 100)
    results = User.search_by_name_and_username(params[:query])
                  .where.not(id: current_user.id)
                  .where.not(id: current_user.friends.select(:id))
                  .limit(@limit + 1).to_a
    @more = results.size > @limit
    @results = results.first(@limit)
  end

  def add_friend
    friend = User.find(params[:id])
    current_user.friend_request(friend)
    redirect_back fallback_location: friends_path
  end

  def accept_friend
    friend = User.find(params[:id])
    current_user.accept_request(friend)
    if current_user.friends_with?(friend)
      # Friends are contacts too: add each other to your contact lists (reuses a contact already linked by phone)
      current_user.contact_for!(friend)
      friend.contact_for!(current_user)
    end
    redirect_to friends_path(tab: "requests")
  end

  def decline_friend
    current_user.decline_request(User.find(params[:id]))
    redirect_to friends_path(tab: "requests")
  end

  # Unfriend (both ways). Contacts stay, so past challenges and memories are kept.
  def remove_friend
    friend = User.find(params[:id])
    current_user.remove_friend(friend)
    redirect_to friends_path, notice: "#{friend.username} removed from your friends."
  end

  private

  # Chat messages friends sent to the current user that they haven't read yet
  def incoming_messages_count
    ChatMessage.unread_for(current_user).count
  end

  # Home's "Today's challenge is done" state, where the reconnect carousel is shown
  def daily_done?
    @current_challenge.nil? && current_user.contacts.any? && !current_user.challenge_available?
  end
end
