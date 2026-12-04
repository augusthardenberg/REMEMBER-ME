class MakeContactsFavouriteNotNull < ActiveRecord::Migration[8.1]
  # favourite was nullable, and Postgres sorts NULL first in DESC order, so non-favourites
  # (e.g. contacts created for friends) showed above the real favourites
  def up
    execute "UPDATE contacts SET favourite = FALSE WHERE favourite IS NULL"
    change_column :contacts, :favourite, :boolean, default: false, null: false
  end

  def down
    change_column :contacts, :favourite, :boolean, default: nil, null: true
  end
end
