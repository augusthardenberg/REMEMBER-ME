module ApplicationHelper
  def display_name(user)
    return "there" unless user

    user.try(:name).presence&.split&.first || user.try(:first_name).presence || user.email.split("@").first.split(/[._-]/).first.capitalize
  end

  def initials(name)
    name.to_s.split.first(2).map { |word| word[0] }.join.upcase.presence || "?"
  end
end
