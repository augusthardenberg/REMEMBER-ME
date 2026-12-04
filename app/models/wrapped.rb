# The home page "Wrapped": your most messaged friends in the in-app chat, Spotify Wrapped style.
# The first one is torn open as "your #1", the next three show in a coverflow.
#
#   wrapped = Wrapped.new(current_user)
#   wrapped.top           # => Wrapped::Friend for the most messaged friend (nil if you never chatted)
#   wrapped.runners_up    # => the next three
class Wrapped
  Friend = Struct.new(:user, :messages_total, :messages_this_week, :challenges_count, :friends_since,
                      keyword_init: true)

  def initialize(user, limit: 4)
    @user = user
    @limit = limit
  end

  def any?
    friends.any?
  end

  def top
    friends.first
  end

  def runners_up
    friends.drop(1)
  end

  # Friends you've exchanged at least one chat message with, most messages first
  # (ties: most messages this week). Counts are both directions.
  def friends
    @friends ||= begin
      totals = message_counts
      week = message_counts(since: 1.week.ago)
      ids = totals.keys.sort_by { |id| [-totals[id], -week.fetch(id, 0)] }.first(@limit)
      build_friends(ids, totals, week)
    end
  end

  private

  def build_friends(ids, totals, week)
    users = User.with_attached_photo.where(id: ids).index_by(&:id)
    challenges = challenge_counts(ids)
    since = friends_since(ids)

    ids.filter_map do |id|
      next unless users[id]

      Friend.new(user: users[id], messages_total: totals[id], messages_this_week: week.fetch(id, 0),
                 challenges_count: challenges.fetch(id, 0), friends_since: since[id])
    end
  end

  # { friend_id => number of chat messages between you and them }
  def message_counts(since: nil)
    scope = ChatMessage.joins(:chat).where(chat: chats_with_friends)
    scope = scope.where(chat_messages: { created_at: since.. }) if since
    other = "CASE WHEN chats.sender_id = #{@user.id.to_i} THEN chats.recipient_id ELSE chats.sender_id END"
    scope.group(Arel.sql(other)).count
  end

  def chats_with_friends
    friend_ids = @user.friends.select(:id)
    @user.chats.where(sender_id: friend_ids).or(@user.chats.where(recipient_id: friend_ids))
  end

  # { friend_id => challenges between you, in either person's list }
  def challenge_counts(ids)
    mine = Challenge.joins(:contact).where(contacts: { asker_id: @user.id, receiver_id: ids })
                    .group("contacts.receiver_id").count
    theirs = Challenge.joins(:contact).where(contacts: { asker_id: ids, receiver_id: @user.id })
                      .group("contacts.asker_id").count
    mine.merge(theirs) { |_id, a, b| a + b }
  end

  # { friend_id => when the request was accepted }
  def friends_since(ids)
    HasFriendship::Friendship.where(friendable_type: "User", friendable_id: @user.id, friend_id: ids, status: 2)
                             .pluck(:friend_id, :updated_at).to_h
  end
end
