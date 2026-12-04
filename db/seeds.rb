require "open-uri"

puts "Seeding test@mail.com..."

user = User.find_or_initialize_by(email: "test@mail.com")
user.password = "123456" if user.new_record?
user.name = "Test"
user.last_name = "User"
user.username = "testuser"
user.phone_number = "+351 910 000 000"
user.save!

# Start clean for this user (challenges are destroyed through contacts)
user.contacts.destroy_all

contacts_data = [
  { first_name: "Sofia",   last_name: "Martínez", phone_number: "+34 612 345 678", favourite: true },
  { first_name: "Lucas",   last_name: "Dubois",   phone_number: "+33 6 12 34 56 78", favourite: false },
  { first_name: "Emma",    last_name: "Schmidt",  phone_number: "+49 151 2345 6789", favourite: true },
  { first_name: "Marco",   last_name: "Rossi",    phone_number: "+39 312 345 6789", favourite: false },
  { first_name: "Ana",     last_name: "Silva",    phone_number: "+351 912 345 678", favourite: false },
  { first_name: "Jack",    last_name: "Thompson", phone_number: "+44 7700 900123", favourite: true },
  { first_name: "Léa",     last_name: "Bernard",  phone_number: "+33 6 98 76 54 32", favourite: false },
  { first_name: "Pablo",   last_name: "García",   phone_number: "+34 678 901 234", favourite: false },
  { first_name: "Nina",    last_name: "Jansen",   phone_number: "+31 6 1234 5678", favourite: false },
  { first_name: "Tom",     last_name: "Becker",   phone_number: "+49 160 9876 5432", favourite: true }
]

contacts = contacts_data.map { |attrs| user.contacts.create!(attrs) }
puts "  #{contacts.size} contacts created"

completed_challenges = [
  { contact: contacts[1], category: "call",          content: "Call Lucas just to ask what he had for lunch. If you're still talking 5 minutes later, you win." },
  { contact: contacts[2], category: "message",       content: "Send Emma the last photo in your camera roll. No context. None." },
  { contact: contacts[3], category: "video_message", content: "Send Marco a video of your best impression of him. Under 15 seconds, and no apologising." },
  { contact: contacts[4], category: "voice_message", content: "Send Ana a voice message with your day told as a weather forecast. Sunny spells, high chance of naps." },
  { contact: contacts[5], category: "call",          content: "Call Jack and tell him about the most boring thing that happened to you today. Go into way too much detail." }
]

completed_challenges.each_with_index do |attrs, i|
  user_date = (i + 1).weeks.ago
  Challenge.create!(attrs.merge(status: "completed", created_at: user_date, updated_at: user_date))
end
puts "  #{completed_challenges.size} completed challenges created"

Challenge.create!(
  contact: contacts[0],
  category: "message",
  content: "Send Sofia three emojis that sum up your week and make them guess the story.",
  status: "created"
)
puts "  1 active challenge created"

# Same numbers as their contacts above, so those contacts get linked to these accounts (contact.receiver)
# App friends. Their numbers match the Sofia/Lucas/Emma contacts above, so those contacts get
# linked to these accounts instead of appearing twice in the contacts list.
friends_data = [
  { email: "sofia@mail.com", username: "sofia", name: "Sofia", last_name: "Martínez",
    phone_number: "+34 612 345 678", photo_url: "https://randomuser.me/api/portraits/women/44.jpg" },
  { email: "lucas@mail.com", username: "lucas", name: "Lucas", last_name: "Dubois",
    phone_number: "+33 6 12 34 56 78", photo_url: "https://randomuser.me/api/portraits/men/32.jpg" },
  { email: "emma@mail.com",  username: "emma",  name: "Emma",  last_name: "Schmidt",
    phone_number: "+49 151 2345 6789", photo_url: "https://randomuser.me/api/portraits/women/65.jpg" }
]

friends_data.each do |attrs|
  friend = User.find_or_initialize_by(email: attrs[:email])
  friend.password = "123456" if friend.new_record?
  friend.assign_attributes(attrs.except(:email, :photo_url))
  friend.save!

  unless friend.photo.attached?
    begin
      file = URI.parse(attrs[:photo_url]).open
      friend.photo.attach(io: file, filename: "#{attrs[:username]}.jpg", content_type: "image/jpeg")
    rescue StandardError => e
      puts "  Could not attach photo for #{attrs[:username]}: #{e.message}"
    end
  end

  unless user.friends_with?(friend)
    user.friend_request(friend)
    friend.accept_request(user)
  end

  # Friends are contacts too (same as accepting a request in the app)
  user.contact_for!(friend)
  friend.contact_for!(user)
end
puts "  #{friends_data.size} friends created (password 123456)"

# In-app chat history with the seed friends, so the home "Wrapped" has a ranking to show.
# Only seeded into empty chats, so re-running doesn't pile up messages.
chat_lines = [
  "Hey! How are you?", "Long time no see 😄", "Coffee this week?", "I saw this and thought of you",
  "Haha that's so true", "Call you later?", "Miss our chats!", "How was the trip?",
  "Send me the photos!", "Same time next week?"
]
{ "sofia" => 24, "lucas" => 15, "emma" => 9 }.each do |username, count|
  friend = User.find_by!(username: username)
  chat = Chat.find_or_start!(user, friend)
  next if chat.chat_messages.exists?

  count.times do |i|
    author = i.even? ? user : friend
    sent_at = (i * 2).days.ago.change(hour: 9 + (i % 10)) # the first few land in the last week
    chat.chat_messages.create!(user: author, body: chat_lines[i % chat_lines.size], created_at: sent_at,
                               updated_at: sent_at)
  end
end
puts "  Chat history created"

# Friendships made before friends became contacts: give every existing friend a contact, for
# everyone in the database (safe to re-run, existing contacts are reused)
User.find_each { |u| u.friends.each { |f| u.contact_for!(f) } }
puts "  Friends added to everyone's contacts"

puts "Done! Log in with test@mail.com / 123456"
