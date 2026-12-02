puts "Seeding test@mail.com..."

user = User.find_or_initialize_by(email: "test@mail.com")
user.password = "123456" if user.new_record?
user.name = "Test"
user.last_name = "User"
user.username = "testuser"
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
  { contact: contacts[1], category: "call",    content: "Give Lucas a call and ask how the new job is going." },
  { contact: contacts[2], category: "message", content: "Send Emma a photo that reminds you of a trip you took together." },
  { contact: contacts[3], category: "meet",    content: "Grab a coffee with Marco this week." },
  { contact: contacts[4], category: "message", content: "Send Ana a voice note telling her about your week." },
  { contact: contacts[5], category: "call",    content: "Call Jack and plan your next get-together." }
]

completed_challenges.each_with_index do |attrs, i|
  user_date = (i + 1).weeks.ago
  Challenge.create!(attrs.merge(status: "completed", created_at: user_date, updated_at: user_date))
end
puts "  #{completed_challenges.size} completed challenges created"

Challenge.create!(
  contact: contacts[0],
  category: "message",
  content: "Send Sofia a message reminding her of your favourite memory together.",
  status: "created"
)
puts "  1 active challenge created"

puts "Done! Log in with test@mail.com / 123456"
