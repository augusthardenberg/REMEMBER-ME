class ChatsController < ApplicationController
  def index
    # The list is the user's friends (Users, not Chats); each card links to the existing chat if there is one
    chats = policy_scope(Chat)
    @chats_by_friend = chats.index_by { |chat| chat.sender_id == current_user.id ? chat.recipient_id : chat.sender_id }
    @last_messages = ChatMessage.latest_per_chat(chats).index_by(&:chat_id)
    @unread_counts = ChatMessage.unread_for(current_user).group(:chat_id).count # { chat_id => 3 }

    # Friends you haven't talked to yet first (A–Z), so new friends stand out, then the most recent conversations
    @friends = current_user.friends.with_attached_photo.sort_by do |friend|
      last = @last_messages[@chats_by_friend[friend.id]&.id]
      last ? [1, -last.created_at.to_f, ""] : [0, 0, display_name_for(friend).downcase]
    end
  end

  def show
    @chat = Chat.find(params[:id])
    authorize @chat
    @friend = @chat.other_user(current_user)
    mark_as_read unless request.headers["X-Sec-Purpose"] == "prefetch" # hovering a link isn't reading it
    @messages = @chat.chat_messages.with_attached_media.order(:created_at)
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

  # Opening the chat reads everything the friend sent. A live morph refresh runs `show` again,
  # so messages that arrive while you're looking at the chat are marked read too.
  def mark_as_read
    unread = @chat.chat_messages.where.not(user: current_user).where(read_at: nil)
    return unless unread.update_all(read_at: Time.current).positive?

    ChatMessage.broadcast_nav_badge(current_user) # navbar counter in your other tabs
  end

  def display_name_for(user)
    user.name.presence || user.username.to_s
  end
end
