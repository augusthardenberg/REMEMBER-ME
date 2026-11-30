class CreateContacts < ActiveRecord::Migration[8.1]
  def change
    create_table :contacts do |t|
      t.references :asker, null: false, foreign_key: {to_table: :users}
      t.references :receiver, null: true, foreign_key: {to_table: :users}
      t.string :first_name
      t.string :last_name
      t.string :phone_number
      t.boolean :favourite

      t.timestamps
    end
  end
end
