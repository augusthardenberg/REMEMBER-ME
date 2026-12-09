module ChatsHelper
  # Every friend gets their own colour (avatar ring, card accent, their chat bubbles).
  # Picked from the user id so it stays the same everywhere. Palette lives in pages/_chats.scss.
  FRIEND_HUES = 6

  def friend_hue_class(user)
    "rm-hue-#{(user.id % FRIEND_HUES) + 1}"
  end

  # A contact's colour: the friend's own chat colour if they're on the app, otherwise one picked from the
  # contact id (looks random, but stays the same on every visit)
  def contact_hue_class(contact)
    return friend_hue_class(contact.receiver) if contact.receiver

    "rm-hue-#{(contact.id % FRIEND_HUES) + 1}"
  end

  def full_name(user)
    [user.name, user.last_name].compact_blank.join(" ").presence || display_name(user)
  end

  MEDIA_PREVIEWS = { image: "📷 Photo", video: "🎥 Video", audio: "🎤 Voice message" }.freeze

  def chat_day_label(time)
    date = time.to_date
    return "Today" if date == Date.current
    return "Yesterday" if date == Date.yesterday
    return time.strftime("%a %-d %b") if date > 6.days.ago.to_date

    time.strftime(date.year == Date.current.year ? "%-d %b" : "%-d %b %Y")
  end

  def chat_list_time(time)
    date = time.to_date
    return time.strftime("%H:%M") if date == Date.current
    return "Yesterday" if date == Date.yesterday
    return time.strftime("%a") if date > 6.days.ago.to_date

    time.strftime("%-d %b")
  end

  # 75 → "1:15" (voice messages and videos)
  def format_duration(seconds)
    return unless seconds

    "#{seconds / 60}:#{format('%02d', seconds % 60)}"
  end

  # One-line text for chat lists: the message, or what was sent ("🎤 Voice message · 0:12")
  def message_preview(message)
    return message.body if message.body.present?

    label = MEDIA_PREVIEWS.fetch(message.media_kind, "")
    message.media_duration ? "#{label} · #{format_duration(message.media_duration)}" : label
  end
end
