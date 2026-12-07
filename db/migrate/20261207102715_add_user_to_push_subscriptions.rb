class AddUserToPushSubscriptions < ActiveRecord::Migration[8.1]
  def change
    # Subscriptions saved before this had no owner. Drop them: the browser sends its subscription
    # again (now with the user) the next time the push controller connects.
    reversible { |dir| dir.up { execute "DELETE FROM push_subscriptions" } }
    add_reference :push_subscriptions, :user, null: false, foreign_key: true
  end
end
