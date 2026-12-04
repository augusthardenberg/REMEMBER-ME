class ChatsController < ApplicationController
  def index
    # The list is the user's friends (Users, not Chats); each card links to the existing chat if there is one
    chats = policy_scope(Chat)
    @chats_by_friend = chats.index_by { |chat| chat.sender_id == current_user.id ? chat.recipient_id : chat.sender_id }
    @last_messages = last_messages_for(chats)

    # Most recent conversations first, then friends you haven't talked to yet (A–Z)
    @friends = current_user.friends.with_attached_photo.sort_by do |friend|
      last = @last_messages[@chats_by_friend[friend.id]&.id]
      last ? [0, -last.created_at.to_f, ""] : [1, 0, display_name_for(friend).downcase]
    end
  end

  def show
    @chat = Chat.find(params[:id])
    authorize @chat
    @friend = @chat.other_user(current_user)
    @messages = @chat.chat_messages.with_attached_photo.order(:created_at)
    # Opening the chat marks the friend's messages as read (also on live morph refreshes)
    @chat.chat_messages.unread_for(current_user).update_all(read_at: Time.current)
    @chat_message = ChatMessage.new
    @open_bonus = current_user.challenges.where(bonus: true).where.not(status: "completed").joins(:contact).find_by(contacts: { receiver_id: @friend.id })
  end

  def create
    recipient = current_user.friends.find(params[:recipient_id])
    @chat = Chat.between(current_user, recipient).first || Chat.new(sender: current_user, recipient: recipient)
    authorize @chat
    @chat.save! if @chat.new_record?
    redirect_to chat_path(@chat)
  end

  private

  # { chat_id => its newest ChatMessage }, in one query (Postgres DISTINCT ON)
  def last_messages_for(chats)
    ChatMessage.where(chat: chats)
               .select("DISTINCT ON (chat_id) chat_messages.*")
               .order(:chat_id, created_at: :desc)
               .index_by(&:chat_id)
  end

  def display_name_for(user)
    user.name.presence || user.username.to_s
  end
end
