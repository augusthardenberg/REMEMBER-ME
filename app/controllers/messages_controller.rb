class MessagesController < ApplicationController
  before_action :set_chat
  # No index action here, so the inherited Pundit callbacks (which name :index) would raise
  # in test (raise_on_missing_callback_actions). Drop them and re-add the one that applies.
  skip_after_action :verify_authorized, :verify_policy_scoped, raise: false
  after_action :verify_authorized

  def create
    @chat_message = @chat.chat_messages.new(chat_message_params)
    @chat_message.user = current_user
    authorize @chat_message
    complete_open_challenges if @chat_message.save
    redirect_to chat_path(@chat)
  end

  private

  # Chatting with a friend counts as doing any open challenge (daily or bonus) you have with them.
  # Shown as a flash on the chat page (autodismiss_controller.js hides it after 5 s).
  def complete_open_challenges
    friend = @chat.other_user(current_user)
    open = current_user.challenges.where.not(status: "completed")
                       .joins(:contact).where(contacts: { receiver_id: friend.id }).to_a
    return if open.empty?

    open.each { |challenge| challenge.update!(status: "completed") }
    flash[:notice] = "Challenge completed! 🔥"
    # @streak was set before (ApplicationController#set_streak): if it grew, the header animates
    flash[:streak_up] = true if current_user.calculate_streak > @streak.to_i
  end

  def set_chat
    @chat = Chat.find(params[:chat_id])
  end

  def chat_message_params
    params.require(:chat_message).permit(:body, :media, :media_duration)
  end
end
