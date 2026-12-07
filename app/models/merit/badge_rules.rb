# Be sure to restart your server when you modify this file.
#
# +grant_on+ accepts:
# * Nothing (always grants)
# * A block which evaluates to boolean (recieves the object as parameter)
# * A block with a hash composed of methods to run on the target object with
#   expected values (+votes: 5+ for instance).
#
# +grant_on+ can have a +:to+ method name, which called over the target object
# should retrieve the object to badge (could be +:user+, +:self+, +:follower+,
# etc). If it's not defined merit will apply the badge to the user who
# triggered the action (:action_user by default). If it's :itself, it badges
# the created object (new user for instance).
#
# The :temporary option indicates that if the condition doesn't hold but the
# badge is granted, then it's removed. It's false by default (badges are kept
# forever).

module Merit
  class BadgeRules
    include Merit::BadgeRulesMethods

    def initialize
      # If it creates user, grant badge
      # Should be "current_user" after registration for badge to be granted.
      # Find badge by badge_id, badge_id takes presidence over badge
      # grant_on 'users#create', badge_id: 7, badge: 'just-registered', to: :itself

      # Welcome (badge 1) is granted in User's after_create_commit, so seeded users get it too

      grant_on "profiles#update", badge_id: 2, model_name: "User", temporary: true do |user|
        user.photo.attached?
      end

      # Favourites
      [1, 3, 5].each do |count|
        grant_on "contacts#favourite", badge: "Inner circle", level: count, temporary: true do |contact|
          contact.asker.contacts.where(favourite: true).count >= count
        end
      end

      # Streak
      [3, 7, 30].each do |days|
        grant_on "challenges#update", badge: "On fire", level: days do |challenge|
          challenge.completed? && challenge.contact.asker.calculate_streak >= days
        end
      end

      # Baby Challenge: first completed challenge
      grant_on "challenges#update", badge_id: 9 do |challenge|
        challenge.completed?
      end

      # Challenge Boss: 10 completed challenges
      grant_on "challenges#update", badge_id: 10 do |challenge|
        challenge.completed? && challenge.contact.asker.challenges.completed.count >= 10
      end

      # Social Butterfly: completed challenges with 5 / 10 different contacts
      [5, 10].each do |people|
        grant_on "challenges#update", badge: "Social Butterfly", level: people do |challenge|
          challenge.completed? &&
            challenge.contact.asker.challenges.completed.distinct.count(:contact_id) >= people
        end
      end

      # Old Friends: 5 completed challenges with the same contact
      grant_on "challenges#update", badge_id: 13 do |challenge|
        challenge.completed? && challenge.contact.challenges.completed.count >= 5
      end

      # Quick Draw: completed on the same day the challenge was spun
      grant_on "challenges#update", badge_id: 14 do |challenge|
        challenge.completed? && challenge.created_at.to_date == Date.current
      end

      # Here to Stay: member for 7 / 30 / 365 days, checked when the home page loads
      [7, 30, 365].each do |days|
        grant_on "pages#home", badge: "Here to Stay", level: days, model_name: "User" do |user|
          user.created_at <= days.days.ago
        end
      end

      # If it has 10 comments, grant commenter-10 badge
      # grant_on 'comments#create', badge: 'commenter', level: 10 do |comment|
      #   comment.user.comments.count == 10
      # end

      # If it has 5 votes, grant relevant-commenter badge
      # grant_on 'comments#vote', badge: 'relevant-commenter',
      #   to: :user do |comment|
      #
      #   comment.votes.count == 5
      # end

      # Changes his name by one wider than 4 chars (arbitrary ruby code case)
      # grant_on 'registrations#update', badge: 'autobiographer',
      #   temporary: true, model_name: 'User' do |user|
      #
      #   user.name.length > 4
      # end
    end
  end
end
