class ChatsController < ApplicationController
  def index
    # The list is the user's friends (Users, not Chats), already limited to current_user
    @friends = current_user.friends
    skip_policy_scope
  end

  def show
    @chat = Chat.find(params[:id])
    authorize @chat
    @messages = @chat.chat_messages.includes(:user).order(:created_at)
    @chat_message = ChatMessage.new
  end

  def create
    recipient = current_user.friends.find(params[:recipient_id])
    @chat = Chat.between(current_user, recipient).first || Chat.new(sender: current_user, recipient: recipient)
    authorize @chat
    @chat.save! if @chat.new_record?
    redirect_to chat_path(@chat)
  end
end
