module ApplicationHelper
  def display_name(user)
    return "there" unless user

    user.try(:name).presence&.split&.first || user.try(:first_name).presence || user.email.split("@").first.split(/[._-]/).first.capitalize
  end
end
