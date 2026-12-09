class User < ApplicationRecord
  has_friendship
  has_merit
  include HasPhoneNumber

  # Every new user gets "Welcome" (badge 1), however the account is created (sign-up, seeds, console)
  after_create_commit { add_badge(1) }

  # Include default devise modules. Others available are:
  # :confirmable, :lockable, :timeoutable, :trackable and :omniauthable
  devise :database_authenticatable, :registerable,
         :recoverable, :rememberable, :validatable,
         authentication_keys: [:login]

  # Virtual attribute: lets users log in with either username or email
  attr_writer :login

  include PgSearch::Model

  pg_search_scope :search_by_name_and_username,
                  against: %i[username name last_name],
                  using: { tsearch: { prefix: true } }

  def login
    @login || username || email
  end

  def self.find_for_database_authentication(warden_conditions)
    conditions = warden_conditions.dup
    login = conditions.delete(:login)&.strip&.downcase
    if login.present?
      where(conditions.to_h)
        .where("lower(username) = :value OR lower(email) = :value", value: login)
        .first
    elsif conditions.key?(:username) || conditions.key?(:email)
      where(conditions.to_h).first
    end
  end
  has_many :contacts, foreign_key: :asker_id, dependent: :destroy
  has_many :challenges, through: :contacts
  validates :username, presence: true, uniqueness: { case_sensitive: false },
                       format: { without: /@/, message: "can't contain @" }
  validates :name, presence: true

  # The WhatsApp number is the user's identity: challenge messages go there, and contacts with
  # this number are linked to this account (contact.receiver). Required for new accounts; existing
  # accounts without one keep working until they set it, after which it can't be removed.
  validates :phone_number, presence: true, if: -> { new_record? || will_save_change_to_phone_number? }
  validate :phone_number_not_taken
  after_save :link_contacts_with_my_number, if: :saved_change_to_phone_number?
  validates :last_name, presence: true

  # Is this the account whose WhatsApp number is connected to Whapi (APP_WHATSAPP_NUMBER)?
  # Only one number can be connected for the demo, and Whapi's contact list is that phone's
  # address book, so only this user may see and import it.
  def whatsapp_owner?
    app_number = ENV["APP_WHATSAPP_NUMBER"].to_s.gsub(/\D/, "")
    app_number.present? && whatsapp_number == app_number
  end

  # Can the user spin the roulette for a new challenge right now?
  # One challenge per day. Unlimited mode is parked for now; to bring it back, restore:
  #   Challenge.unlimited? || !challenges.where(created_at: Time.current.all_day).exists?
  # Bonus challenges don't count.
  def challenge_available?
    !challenges.daily.where(created_at: Time.current.all_day).exists?
  end

  # A friend for the home "reconnect" carousel, with the last message of your in-app chat (nil if you never chatted)
  Reconnect = Struct.new(:friend, :last_message)

  # Up to `limit` random friends, the ones you haven't spoken to for the longest first (never spoken = first of all)
  def reconnect_suggestions(limit: 10)
    picks = friends.with_attached_photo.to_a.sample(limit)
    ids = picks.map(&:id)
    my_chats = chats.where("sender_id IN (:ids) OR recipient_id IN (:ids)", ids: ids).to_a
    last_messages = ChatMessage.latest_per_chat(my_chats).index_by(&:chat_id)

    reconnects = picks.map do |friend|
      chat = my_chats.find { |c| c.participant?(friend) }
      Reconnect.new(friend, chat && last_messages[chat.id])
    end
    reconnects.sort_by { |r| r.last_message&.created_at || Time.zone.at(0) }
  end

  def calculate_streak
    days = challenges.where(status: "completed")
                     .pluck(:updated_at)
                     .map(&:to_date)
                     .uniq

    streak = 0
    day = Date.current
    day -= 1 unless days.include?(day)
    while days.include?(day)
      streak += 1
      day -= 1
    end
    streak
  end

  has_one_attached :photo
  has_many :messages, dependent: :destroy
  has_many :push_subscriptions, dependent: :destroy # browsers that get web push notifications

  # In-app chat: a user can be in a chat as the one who started it (sender) or the other person (recipient)
  has_many :sent_chats,     class_name: "Chat", foreign_key: :sender_id,    dependent: :destroy
  has_many :received_chats, class_name: "Chat", foreign_key: :recipient_id, dependent: :destroy
  has_many :chat_messages, dependent: :destroy

  # All chats this user is part of, whichever side they're on
  def chats
    Chat.where(sender: self).or(Chat.where(recipient: self))
  end

  # Picks a random contact, favourites weighted higher (see Contact::FAVOURITE_WEIGHT)
  def random_contact
    contacts.to_a.flat_map { |c| [c] * c.roulette_weight }.sample
  end

  # The contact in my list that points to this app user, created if missing. Friends live in the
  # contacts table this way, so they show on the contacts page and can come up in the roulette.
  def contact_for!(user)
    contacts.find_by(receiver: user) ||
      contacts.create!(receiver: user, first_name: user.name.presence || user.username,
                       last_name: user.last_name, phone_number: user.phone_number.presence)
  end

  def create_random_challenge!
    contact = random_contact
    return if contact.nil?

    Challenge.create!(contact: contact, status: "created")
  end

  private

  def phone_number_not_taken
    return if whatsapp_number.blank?
    return unless User.with_whatsapp_number(whatsapp_number).where.not(id: id).exists?

    errors.add(:phone_number, "is already used by another account")
  end

  # Every contact (in anyone's list) with this number now points to this account
  def link_contacts_with_my_number
    Contact.where(receiver_id: id).update_all(receiver_id: nil) # number changed: drop old links
    return if whatsapp_number.blank?

    # One contact per list: skip lists that already link to me (e.g. added as a friend) and, if
    # someone saved my number twice, link only their oldest contact
    first_ids = Contact.with_whatsapp_number(whatsapp_number)
                       .where.not(asker_id: id)
                       .where.not(asker_id: Contact.where(receiver_id: id).select(:asker_id))
                       .group(:asker_id).minimum(:id).values
    Contact.where(id: first_ids).update_all(receiver_id: id)
  end
end
