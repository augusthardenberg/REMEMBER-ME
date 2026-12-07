class AddMediaDurationToChatMessages < ActiveRecord::Migration[8.1]
  def change
    add_column :chat_messages, :media_duration, :integer
  end
end
