namespace :user do
  desc "Create a random challenge (random contact, category and content) for every user"
  task create_challenge: :environment do
    User.find_each do |user|
      contact = user.random_contact
      next if contact.nil?

      Challenge.create!(contact: contact, status: "created", **Challenge.random_idea_for(contact))
    end
  end
end
