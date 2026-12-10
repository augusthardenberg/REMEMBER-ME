# A challenge completed outside the app (on WhatsApp) can't flash a toast in the user's browser, so the
# "Challenge completed! 🔥" toast and the streak animation wait here until the user next opens the app.
class AddPendingCelebrationToUsers < ActiveRecord::Migration[8.1]
  def change
    add_column :users, :pending_notice, :string
    add_column :users, :pending_streak_up, :boolean, default: false, null: false
  end
end
