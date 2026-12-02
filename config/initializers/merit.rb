# Use this hook to configure merit parameters
Merit.setup do |config|
  # Check rules on each request or in background
  # config.checks_on_each_request = true

  # Add application observers to get notifications when reputation changes.
  # config.add_observer 'MyObserverClassName'

  # Define :user_model_name. This model will be used to grant badge if no
  # `:to` option is given. Default is 'User'.
  # config.user_model_name = 'User'

  # Define :current_user_method. Similar to previous option. It will be used
  # to retrieve :user_model_name object if no `:to` option is given. Default
  # is "current_#{user_model_name.downcase}".
  # config.current_user_method = 'current_user'
end

# Create application badges (uses https://github.com/norman/ambry)
# Rails.application.reloader.to_prepare do
#   badge_id = 0
#   [{
#     id: (badge_id = badge_id+1),
#     name: 'just-registered'
#   }, {
#     id: (badge_id = badge_id+1),
#     name: 'best-unicorn',
#     custom_fields: { category: 'fantasy' }
#   }].each do |attrs|
#     Merit::Badge.create! attrs
#   end
# end
Rails.application.reloader.to_prepare do
  Merit::Badge.create!(
    id: 1,
    name: "Welcome",
    description: "Just joined",
    custom_fields: { sprite: :hello }
  )

  Merit::Badge.create!(
    id: 2,
    name: "Photographer",
    description: "You added a profile picture!",
    custom_fields: { sprite: :camera }
  )

  # Inner circle: levels 1, 3, 5 favourites
  Merit::Badge.create!(id: 3, name: "Inner circle", level: 1, description: "Your first favourite contact",
                       custom_fields: { sprite: :star })
  Merit::Badge.create!(id: 4, name: "Inner circle", level: 3, description: "3 favourite contacts",
                       custom_fields: { sprite: :star })
  Merit::Badge.create!(id: 5, name: "Inner circle", level: 5, description: "5 favourite contacts",
                       custom_fields: { sprite: :star })

  # On fire: streak of 3, 7, 30 days
  Merit::Badge.create!(id: 6, name: "On fire", level: 3,  description: "3-day streak", custom_fields: { sprite: :flame })
  Merit::Badge.create!(id: 7, name: "On fire", level: 7,  description: "7-day streak", custom_fields: { sprite: :flame })
  Merit::Badge.create!(id: 8, name: "On fire", level: 30, description: "30-day streak", custom_fields: { sprite: :flame })

  Merit::Badge.create!(
    id: 9,
    name: "Baby Challenge",
    description: "One down. Somebody's day just got better.",
    custom_fields: { sprite: :sprout }
  )

  Merit::Badge.create!(
    id: 10,
    name: "Challenge Boss",
    description: "Ten challenges done. You run this friendship thing now.",
    custom_fields: { sprite: :crown }
  )

  # Social Butterfly: reconnected with 5 / 10 different people
  Merit::Badge.create!(id: 11, name: "Social Butterfly", level: 5,
                       description: "Five different people you connected to. Your phone is busy.",
                       custom_fields: { sprite: :butterfly })
  Merit::Badge.create!(id: 12, name: "Social Butterfly", level: 10,
                       description: "Ten people heard from you. Basically a mayor.",
                       custom_fields: { sprite: :butterfly })

  Merit::Badge.create!(id: 13, name: "Old Friends",
                       description: "Five catch-ups with the same person. It's a tradition now.",
                       custom_fields: { sprite: :hearts })

  Merit::Badge.create!(id: 14, name: "Quick Draw",
                       description: "Spun it and did it the same day. No overthinking.",
                       custom_fields: { sprite: :bolt })

  # Here to Stay: member for a week / month / year (level = days since sign-up)
  Merit::Badge.create!(id: 15, name: "Here to Stay", level: 7,
                       description: "One week with us. Your friends are starting to notice.",
                       custom_fields: { sprite: :calendar })
  Merit::Badge.create!(id: 16, name: "Here to Stay", level: 30,
                       description: "One month in. This is a habit now.",
                       custom_fields: { sprite: :calendar })
  Merit::Badge.create!(id: 17, name: "Here to Stay", level: 365,
                       description: "A whole year of remembering people. Legend.",
                       custom_fields: { sprite: :calendar })
end
