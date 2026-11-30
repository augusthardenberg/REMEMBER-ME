class PagesController < ApplicationController
  def home
    # Placeholder data until challenges/contacts are wired up
    @streak = 7
    @todays_friend = {
      name: "Sofia Martínez",
      location: "Barcelona, Spain",
      photo_url: "https://i.pravatar.cc/400?img=47"
    }
    @journey = [
      { icon: "fa-trophy",       value: 23, label: "Challenges completed", description: "Daily challenges you've finished so far." },
      { icon: "fa-user-group",   value: 12, label: "Friends connected",    description: "People you've reached out to again." },
      { icon: "fa-fire",         value: @streak, label: "Current streak",  description: "Days in a row you've completed a challenge." },
      { icon: "fa-envelope",     value: 3,  label: "Incoming messages",    description: "Friends who've written back to you." }
    ]
  end

  def challenge
  end
end
