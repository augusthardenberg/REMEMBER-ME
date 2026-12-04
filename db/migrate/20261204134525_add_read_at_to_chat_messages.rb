class AddReadAtToChatMessages < ActiveRecord::Migration[8.1]
  def change
    add_column :chat_messages, :read_at, :datetime
  end
end
