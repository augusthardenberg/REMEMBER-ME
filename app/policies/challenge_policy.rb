class ChallengePolicy < ApplicationPolicy
  class Scope < ApplicationPolicy::Scope
    # Only challenges for contacts that belong to the current user
    def resolve
      scope.joins(:contact).where(contacts: { asker_id: user.id })
    end
  end

  def show?
    owner?
  end

  def create?
    true
  end

  def update?
    owner?
  end

  def discover?
    owner?
  end

  private

  def owner?
    record.contact.asker_id == user.id
  end
end
