class AddBonusToChallenges < ActiveRecord::Migration[8.1]
  def change
    # Bonus challenges are the unlimited extras started from the home carousel; they don't count as the daily one
    add_column :challenges, :bonus, :boolean, default: false, null: false
  end
end
