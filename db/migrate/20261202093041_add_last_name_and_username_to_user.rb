class AddLastNameAndUsernameToUser < ActiveRecord::Migration[8.1]
  def change
     def change
    add_column :users, :last_name, :string
    add_column :users, :username, :string
     end
  end
end
