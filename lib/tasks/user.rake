namespace :user do
  desc "Create the fixed demo challenge for every user, with Maria or Vicent (random) as the contact"
  task create_challenge: :environment do
    content = "Send a selfie copying the face of the last emoji you used. Fully commit to it."

    User.find_each do |user|
      # Vicent gets Maria and Maria gets Vicent; anyone without either as a contact gets a random one
      contact = user.contacts.joins(:receiver).where(receiver: { username: %w[maria vicent] }).sample ||
                user.random_contact
      next if contact.nil?

      Challenge.create!(contact: contact, status: "created", category: "message", content: content)
    end
  end
end
