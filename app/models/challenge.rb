class Challenge < ApplicationRecord
  belongs_to :contact
  has_many :messages, dependent: :destroy

  # Tell the user's open pages to refresh when a challenge is created (e.g. by the rake task)
  after_create_commit -> { broadcast_refresh_to contact.asker, :challenges }
  enum :status, { created: "created", started: "started", completed: "completed" }
  # What the user has revealed so far (nil = nothing): "name" after tapping the polaroid on home,
  # "all" after scratching the card. Prefixed because `name`/`all` would clash with Challenge.name/Challenge.all
  enum :discovered, { name: "name", task: "task", all: "all" }, prefix: true

  DISCOVERY_ORDER = [nil, "name", "task", "all"].freeze

  STATUS_LABELS = { "created" => "Not started", "started" => "In progress", "completed" => "Completed" }.freeze

  # The only ways a user can get in touch for a challenge
  CATEGORIES = {
    "call" => { label: "Phone call", icon: "fa-solid fa-phone" },
    "message" => { label: "Message", icon: "fa-solid fa-comment" },
    "voice_message" => { label: "Voice message", icon: "fa-solid fa-microphone" },
    "video_message" => { label: "Video message", icon: "fa-solid fa-video" }
  }.freeze

  # Challenge ideas, see config/challenges.yml
  IDEAS = YAML.load_file(Rails.root.join("config/challenges.yml")).map(&:symbolize_keys).freeze

  validates :category, inclusion: { in: CATEGORIES.keys }, allow_blank: true

  # The roulette's one-per-day challenge vs. the unlimited bonus ones started from the home carousel
  scope :daily, -> { where(bonus: false) }

  # Normally one challenge per day. Unlimited in development, or anywhere with UNLIMITED_CHALLENGES=true (for testing)
  def self.unlimited?
    Rails.env.development? || ENV["UNLIMITED_CHALLENGES"] == "true"
  end

  # Random idea for this contact as { category:, content: }, avoiding ones they already had when possible
  def self.random_idea_for(contact)
    used = contact.challenges.pluck(:content)
    ideas = IDEAS.map { |idea| { category: idea[:category], content: format(idea[:text], name: contact.first_name) } }
    (ideas.reject { |idea| used.include?(idea[:content]) }.presence || ideas).sample
  end

  def name_discovered?
    discovered.present?
  end

  def task_discovered?
    discovered_task? || discovered_all?
  end

  # Moves discovery forward to `step` ("name", "task" or "all"). Never goes back, so revealing the
  # name again after scratching keeps the card uncovered. Unknown steps are ignored.
  def discover!(step)
    step = step.to_s
    return unless DISCOVERY_ORDER.include?(step) && step.present?
    return if DISCOVERY_ORDER.index(step) <= DISCOVERY_ORDER.index(discovered)

    update!(discovered: step)
  end

  def status_label
    STATUS_LABELS.fetch(status.to_s, status.to_s.humanize)
  end

  def category_label
    CATEGORIES.dig(category, :label) || category.to_s.humanize
  end

  def category_icon
    CATEGORIES.dig(category, :icon) || "fa-solid fa-hand-holding-heart"
  end
end
