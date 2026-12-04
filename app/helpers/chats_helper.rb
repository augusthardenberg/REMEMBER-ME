module ChatsHelper
  # Every friend gets their own colour (avatar ring, card accent, their chat bubbles).
  # Picked from the user id so it stays the same everywhere. Palette lives in pages/_chats.scss.
  FRIEND_HUES = 6

  def friend_hue_class(user)
    "rm-hue-#{(user.id % FRIEND_HUES) + 1}"
  end

  def full_name(user)
    [user.name, user.last_name].compact_blank.join(" ").presence || display_name(user)
  end

  # One-line text for chat lists: the message, or "📷 Photo" when it's just a picture
  def message_preview(message)
    message.body.presence || (message.photo.attached? ? "📷 Photo" : "")
  end

  # "Today" / "Yesterday" / "Mon 3 Nov" / "3 Nov 2025" for the separators between days
  def chat_day_label(time)
    date = time.to_date
    return "Today" if date == Date.current
    return "Yesterday" if date == Date.yesterday
    return time.strftime("%a %-d %b") if date > 6.days.ago.to_date

    time.strftime(date.year == Date.current.year ? "%-d %b" : "%-d %b %Y")
  end

  # Compact time for the chat list: "14:32", "Yesterday", "Mon", "3 Nov"
  def chat_list_time(time)
    date = time.to_date
    return time.strftime("%H:%M") if date == Date.current
    return "Yesterday" if date == Date.yesterday
    return time.strftime("%a") if date > 6.days.ago.to_date

    time.strftime("%-d %b")
  end
end
