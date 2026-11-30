class CreateChallenges < ActiveRecord::Migration[8.1]
  def change
    create_table :challenges do |t|
      t.text :content
      t.string :category
      t.references :contact, null: false, foreign_key: true
      t.string :status

      t.timestamps
    end
  end
end
