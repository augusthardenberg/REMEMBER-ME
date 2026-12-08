class AddDiscoveredToChallenges < ActiveRecord::Migration[8.1]
  def change
    add_column :challenges, :discovered, :string
  end
end
