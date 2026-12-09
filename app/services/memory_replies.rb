# The friend's first reply to each challenge, for the Memories page: { challenge_id => ChatMessage or Message }.
# For app friends it's their first message in your in-app chat after the challenge (and before your next
# challenge with them); otherwise, or if there's none, their first WhatsApp reply.
class MemoryReplies
  def initialize(user, challenges)
    @user = user
    @challenges = challenges
  end

  def to_h
    chat_replies = first_chat_replies
    @challenges.each_with_object({}) do |challenge, replies|
      reply = chat_replies[challenge.id] || challenge.messages.min_by(&:created_at)
      replies[challenge.id] = reply if reply
    end
  end

  private

  def first_chat_replies
    challenges_by_friend = @challenges.select { |c| c.contact.receiver_id }.group_by { |c| c.contact.receiver_id }
    return {} if challenges_by_friend.empty?

    messages_by_friend = friend_messages(challenges_by_friend.keys)
    challenges_by_friend.each_with_object({}) do |(friend_id, challenges), replies|
      replies.merge!(match(challenges, messages_by_friend.fetch(friend_id, [])))
    end
  end

  # Messages the friends sent in chats with the user since the oldest challenge, oldest first
  def friend_messages(friend_ids)
    ChatMessage.where(chat: @user.chats, user_id: friend_ids)
               .where(created_at: @challenges.map(&:created_at).min..)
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
