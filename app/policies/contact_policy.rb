class ContactPolicy < ApplicationPolicy
  class Scope < ApplicationPolicy::Scope
    # Only contacts the current user created
    def resolve
      scope.where(asker: user)
    end
  end

  def create?
    true
  end
  # new? delegates to create? (see ApplicationPolicy)

  # Page listing WhatsApp contacts to quick-add. It shows the connected phone's address book,
  # so only the owner of that number (APP_WHATSAPP_NUMBER) gets it.
  def whatsapp?
    create? && user.whatsapp_owner?
  end

  def update?
    owner?
  end
  # edit? delegates to update? (see ApplicationPolicy)

  def favourite?
    owner?
  end

  private

  def owner?
    record.asker_id == user.id
  end
end
