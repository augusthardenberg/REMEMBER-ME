namespace :user do
  desc "Create the fixed demo challenge (random contact) for every user"
  task create_challenge: :environment do
    content = "Send a photo of whatever you are doing. Give no context. None"

    User.find_each do |user|
      contact = user.random_contact
      next if contact.nil?

      Challenge.create!(contact: contact, status: "created", category: "message", content: content)
    end
  end
end
