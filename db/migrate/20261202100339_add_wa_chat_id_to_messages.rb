class AddWaChatIdToMessages < ActiveRecord::Migration[8.1]
  def change
    add_column :messages, :wa_chat_id, :string
  end
end
