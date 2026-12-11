# Demo seeds: the team, all friends with each other, a 6-day streak of memories for everyone and a couple
# of weeks of chat history between friends. Tristan is the exception: he signed up an hour ago, so he has
# no friends, contacts, memories or chats yet, only a pending friend request to August.
# Wipes the database first. Every account's password is 123456.

rng = Random.new(42) # same "random" data on every run

puts "Wiping the database..."
ActiveRecord::Base.connection.execute(<<~SQL)
  TRUNCATE chat_messages, chats, messages, challenges, contacts, friendships, users,
           badges_sashes, sashes, merit_actions, merit_activity_logs, merit_score_points, merit_scores,
           active_storage_variant_records, active_storage_attachments, active_storage_blobs
  RESTART IDENTITY CASCADE
SQL

# --- People -----------------------------------------------------------------------------------

people = [
  { name: "Vicent",  last_name: "Molla",      email: "vicent@mail.com",  phone_number: "+34 616 469 941" },
  { name: "August",  last_name: "Hardenberg", email: "august@mail.com",  phone_number: "+49 176 31654665" },
  { name: "Maria",   last_name: "Marques",    email: "maria@mail.com",   phone_number: "+351 915 073 469" },
  { name: "Orlando", last_name: "Leone",      email: "orlando@mail.com", phone_number: "+39 3280590978" },
  { name: "Tebatsi", last_name: "Mubita",     email: "tebatsi@mail.com", phone_number: "+1 (347)8990763" },
  { name: "Tristan", last_name: "Coutens",    email: "tristan@mail.com", phone_number: "+33 767865959" },
  { name: "Yann",    last_name: "Klein",      email: "yann@mail.com",    phone_number: "+81 90 4827 3165" },
]

users = people.to_h do |attrs|
  joined = attrs[:name] == "Tristan" ? 1.hour.ago : 60.days.ago # Tristan is brand new
  user = User.create!(attrs.merge(username: attrs[:name].downcase, password: "123456",
                                  created_at: joined, updated_at: joined))
  [user.username, user]
end
puts "  #{users.size} users created"

# --- Friendships (has_friendship) -------------------------------------------------------------

tristan = users["tristan"]
august = users["august"]
yann = users["yann"]
maria = users["maria"]
vicent = users["vicent"]

friend_pairs = users.values.without(tristan).combination(2).to_a
friend_pairs.each do |a, b|
  a.friend_request(b)
  b.accept_request(a)
  # Friends are contacts too (same as accepting a request in the app)
  a.contact_for!(b)
  b.contact_for!(a)
end
tristan.friend_request(august) # August sees it under "Requests"
puts "  #{friend_pairs.size} friendships, plus Tristan's pending request to August"

# --- Memories (completed challenges) ----------------------------------------------------------
# Their own list, not config/challenges.yml: that file only holds the challenge the app picks
# for the demo, while past memories need variety.
# Everyone has completed one challenge on each of the last 6 days (not today), so the streak
# is 6 and turns 7 with today's challenge. Day 7 is left empty so the streak doesn't go higher.

memory_ideas = [
  { category: "call",
    text: "Call %{name} and tell them about the most boring thing that happened to you today. " \
          "Go into way too much detail." },
  { category: "call",
    text: "Call %{name} just to ask what they had for lunch. If you're still talking 5 minutes later, you win." },
  { category: "call",
    text: "Call %{name} and open with \"So... have you heard the news?\" Then actually come up with some news." },
  { category: "message",
    text: "Send %{name} three emojis that sum up your week and make them guess the story." },
  { category: "voice_message",
    text: "Send %{name} a voice message of you singing the chorus of the first song that pops into your head. " \
          "Bad singing gets bonus points." },
  { category: "video_message",
    text: "Send %{name} a video of your best impression of them. Under 15 seconds, and no apologising." }
]

users.values.without(tristan).each do |user| # Tristan is new: no memories yet
  contacts = user.contacts.to_a
  days_ago = (1..6).to_a + (8..40).to_a.sample(rng.rand(3..5), random: rng)

  days_ago.each do |days|
    contact = contacts.sample(random: rng)
    idea = memory_ideas.sample(random: rng)
    done_at = days.days.ago.change(hour: rng.rand(9..21), min: rng.rand(0..59))
    Challenge.create!(contact: contact, status: "completed", category: idea[:category],
                      content: format(idea[:text], name: contact.first_name),
                      created_at: done_at - rng.rand(1..4).hours, updated_at: done_at)
  end
end
puts "  Memories created (streak: #{users['vicent'].calculate_streak})"

# --- Badges -----------------------------------------------------------------------------------
# Merit grants badges on controller actions (app/models/merit/badge_rules.rb), which seeds never hit,
# so grant here whatever each user's seeded history earns under the same rules. Welcome is automatic.
# (No photos or favourites in the seeds, so no Photographer or Inner circle.)

users.each_value do |user|
  done = user.challenges.completed
  per_contact = done.group(:contact_id).count.values
  streak = user.calculate_streak
  earned = [
    ["On fire", 3, streak >= 3], ["On fire", 7, streak >= 7], ["On fire", 30, streak >= 30],
    ["Baby Challenge", nil, done.any?],
    ["Challenge Boss", nil, done.count >= 10],
    ["Social Butterfly", 5, per_contact.size >= 5], ["Social Butterfly", 10, per_contact.size >= 10],
    ["Old Friends", nil, per_contact.any? { |count| count >= 5 }],
    ["Quick Draw", nil, done.any? { |challenge| challenge.created_at.to_date == challenge.updated_at.to_date }],
    ["Here to Stay", 7, user.created_at <= 7.days.ago], ["Here to Stay", 30, user.created_at <= 30.days.ago],
    ["Here to Stay", 365, user.created_at <= 365.days.ago]
  ]
  earned.each do |name, level, yes|
    user.add_badge(Merit::Badge.find_by_name_and_level(name, level).id) if yes
  end
end
# They're history, not news: no "New badges" toast on first login (it would show them all behind Welcome's
# sprite). Tristan, who just signed up, still gets his Welcome toast.
Merit::BadgesSash.where.not(sash_id: tristan.sash_id).update_all(notified_user: true)
puts "  Badges granted"

# --- Chats ------------------------------------------------------------------------------------
# One short conversation a day (4-5 messages) for 1 to 2 weeks between every pair of friends.
# 0 = the first person of the pair, 1 = the second.

conversations = [
  [[0, "Good morning!! ☀️"], [1, "Morning! Is it though? It's raining here"], [0, "Raining here too, I was being optimistic"],
   [1, "Respect 😂"]],
  [[0, "What are you having for lunch?"], [1, "Leftovers. Again."], [0, "Same. We're living the dream"],
   [1, "Peak adulthood 🍝"], [0, "Next week proper lunch together, deal?"]],
  [[1, "I just saw a dog wearing boots"], [0, "Photo or it didn't happen"], [1, "He was too fast 😭"],
   [0, "Then it didn't happen"], [1, "It HAPPENED"]],
  [[0, "Did you finish that series?"], [1, "Last episode tonight, no spoilers!"], [0, "I would never"],
   [0, "...but the ending 😳"], [1, "STOP"]],
  [[1, "Coffee this week?"], [0, "Yes please, Thursday?"], [1, "Thursday works ☕"], [0, "Same place as always"]],
  [[0, "Rate my day from 1 to 10: missed the bus, spilled coffee, found 5€ in my jacket"],
   [1, "6. The 5€ carries the whole day"], [0, "Fair"], [1, "Buy a croissant with it, upgrade to 7"]],
  [[1, "Guess who just learned how to make bread"], [0, "No way. You??"], [1, "Well, a brick. A bread-shaped brick"],
   [0, "Still counts 🍞"], [1, "My teeth disagree"]],
  [[0, "Song of the day?"], [1, "Something to dance to while doing the dishes"], [0, "Sending you three"],
   [1, "The second one is a banger 🔥"]],
  [[1, "Remember the trip where we got lost for 3 hours?"], [0, "We weren't lost, we were exploring"],
   [1, "With no battery and no map"], [0, "Explorers didn't have maps either"], [1, "They had a compass 😂"]],
  [[0, "I'm at the supermarket, need anything?"], [1, "Chocolate. For emotional reasons"], [0, "Dark or milk?"],
   [1, "Both, it was a long day"], [0, "Say no more 🍫"]],
  [[1, "How's the week going?"], [0, "Busy but good! You?"], [1, "Survived Monday, that's my big win"],
   [0, "Proud of you 👏"]],
  [[0, "Plants update: the basil is still alive"], [1, "Day how many?"], [0, "12. A record"],
   [1, "Don't jinx it 🌿"], [0, "Too late, it looks sad now"]],
  [[1, "Weekend plans?"], [0, "Sleep, then more sleep"], [1, "Ambitious"], [0, "Maybe a walk if the sun comes out"],
   [1, "Let me know, I'll join 🚶"]],
  [[0, "I tried to cook your recipe"], [1, "And??"], [0, "The kitchen survived"], [1, "That's not what I asked 😂"],
   [0, "It was delicious. Mostly"]],
  [[1, "Did you see the sunset today?"], [0, "Yes! The sky was pink"], [1, "Unreal"], [0, "Nature showing off again"]],
  [[0, "Gym today?"], [1, "My legs still hurt from Tuesday"], [0, "Arms day then 💪"], [1, "Fine. But pizza after"],
   [0, "Obviously"]],
  [[1, "I need a movie for tonight, go"], [0, "Comedy or something that makes you cry?"], [1, "Comedy please"],
   [0, "Sending you a list 🍿"], [1, "Legend"]],
  [[0, "Random question: pineapple on pizza?"], [1, "Yes, and I won't apologise"], [0, "Friendship over"],
   [1, "You'll be back 🍍"]],
  [[1, "Just had the best croissant of my life"], [0, "Where??"], [1, "The new bakery near the station"],
   [0, "Going tomorrow morning"], [1, "Get there early, they sell out 🥐"]],
  [[0, "Miss our chats!"], [1, "Me too, life has been crazy"], [0, "Call this weekend?"], [1, "Sunday evening 📞"]],
  [[1, "My cat just knocked my phone off the table"], [0, "Is the phone ok?"], [1, "Yes. The cat looks proud"],
   [0, "Cats are tiny chaos agents 🐈"]],
  [[0, "Tell me something good that happened today"], [1, "The barista remembered my order"],
   [0, "That's huge"], [1, "I'm basically famous now"], [0, "Autographs at 5 😂"]]
]

now = Time.current
chat_rows = []

# Days of chat per pair, so the home "Wrapped" ranking is the same for everyone: Yann #1, Maria #2, Vicent #3.
# A day is 4-5 messages, so the ranges never overlap: Yann chats every conversation (101 messages)
# > Maria-Vicent 19 days (76-95) > Maria-anyone 15 (60-75) > Vicent-anyone 11 (44-55) > the rest 4-8 (16-40).
chat_days = lambda do |pair|
  if pair.include?(yann) then conversations.size
  elsif pair.include?(maria) && pair.include?(vicent) then 19
  elsif pair.include?(maria) then 15
  elsif pair.include?(vicent) then 11
  else rng.rand(4..8)
  end
end

friend_pairs.each do |a, b|
  chat = Chat.create!(sender: a, recipient: b)
  days = chat_days.call([a, b])
  recently_unread = rng.rand < 0.35

  conversations.sample(days, random: rng).each_with_index do |lines, i|
    day = days - i # oldest first, last one yesterday
    sent_at = day.days.ago.change(hour: rng.rand(9..20), min: rng.rand(0..30))

    lines.each do |speaker, body|
      sent_at += rng.rand(1..12).minutes
      read_at = recently_unread && day == 1 ? nil : sent_at + rng.rand(1..30).minutes
      chat_rows << { chat_id: chat.id, user_id: (speaker.zero? ? a : b).id, body: body,
                     created_at: sent_at, updated_at: sent_at, read_at: read_at }
    end
  end
  chat.update_columns(created_at: days.days.ago.beginning_of_day, updated_at: now)
end

ChatMessage.insert_all!(chat_rows) # skips the live-update broadcasts
puts "  #{friend_pairs.size} chats, #{chat_rows.size} messages"

puts "Done! Log in with any of #{users.keys.join(', ')} (or their @mail.com email) / 123456"
