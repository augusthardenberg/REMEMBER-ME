# The friend's first reply to each challenge, for the Memories page:
# { challenge_id => ChatMessage (in-app chat) or Message (WhatsApp) }.
# Both channels are checked and whichever reply was sent first wins, so the memory shows where the
# conversation actually happened. The user's own messages never count, in either channel, and neither does
# the automatic bonus-challenge announcement in the chat.
class MemoryReplies
  def initialize(user, challenges)
    @user = user
    @challenges = challenges
  end

  def to_h
    chat_replies = first_chat_replies
    @challenges.each_with_object({}) do |challenge, replies|
      reply = [chat_replies[challenge.id], first_whatsapp_reply(challenge)].compact.min_by { |r| sent_time(r) }
      replies[challenge.id] = reply if reply
    end
  end

  private

  # WhatsApp messages from the friend: not written from the user's own linked number
  def first_whatsapp_reply(challenge)
    challenge.messages.reject { |message| message.sent_by?(@user) }.min_by(&:sent_time)
  end

  def sent_time(reply)
    reply.is_a?(Message) ? reply.sent_time : reply.created_at
  end

  def first_chat_replies
    challenges_by_friend = @challenges.select { |c| c.contact.receiver_id }.group_by { |c| c.contact.receiver_id }
    return {} if challenges_by_friend.empty?

    messages_by_friend = friend_messages(challenges_by_friend.keys)
    challenges_by_friend.each_with_object({}) do |(friend_id, challenges), replies|
      replies.merge!(match(challenges, messages_by_friend.fetch(friend_id, [])))
    end
  end

  # Messages the friends sent in chats with the user since the oldest challenge, oldest first.
  # IS DISTINCT FROM keeps photo-only messages, whose body is NULL (`where.not` would drop them).
  def friend_messages(friend_ids)
    ChatMessage.where(chat: @user.chats, user_id: friend_ids)
               .where(created_at: @challenges.map(&:created_at).min..)
               .where("chat_messages.body IS DISTINCT FROM ?", ChatMessage::BONUS_ANNOUNCEMENT)
               .with_attached_media.order(:created_at).group_by(&:user_id)
  end

  # Each challenge gets the first message sent between it and the next challenge with the same friend
  def match(challenges, messages)
    sorted = challenges.sort_by(&:created_at)
    sorted.each_with_index.with_object({}) do |(challenge, i), replies|
      ends_at = sorted[i + 1]&.created_at
      reply = messages.find { |m| m.created_at >= challenge.created_at && (ends_at.nil? || m.created_at < ends_at) }
      replies[challenge.id] = reply if reply
    end
  end
end
