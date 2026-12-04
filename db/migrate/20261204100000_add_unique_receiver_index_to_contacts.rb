class AddUniqueReceiverIndexToContacts < ActiveRecord::Migration[8.1]
  def up
    # A user can have two contacts with the same number, and phone linking pointed both at the same
    # app user. Keep the link on the oldest one and unlink the rest (nothing is deleted).
    execute <<~SQL
      UPDATE contacts SET receiver_id = NULL
      WHERE receiver_id IS NOT NULL
        AND id NOT IN (
          SELECT MIN(id) FROM contacts WHERE receiver_id IS NOT NULL GROUP BY asker_id, receiver_id
        )
    SQL

    # Each app user appears at most once in someone's contact list
    add_index :contacts, %i[asker_id receiver_id], unique: true, where: "receiver_id IS NOT NULL"
  end

  def down
    remove_index :contacts, %i[asker_id receiver_id]
  end
end
