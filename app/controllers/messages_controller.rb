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
    @chat_message.save
    redirect_to chat_path(@chat)
  end

  private

  def set_chat
    @chat = Chat.find(params[:chat_id])
  end

  def chat_message_params
    params.require(:chat_message).permit(:body, :media, :media_duration)
  end
end
