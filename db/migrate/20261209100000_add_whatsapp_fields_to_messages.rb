class AddWhatsappFieldsToMessages < ActiveRecord::Migration[8.1]
  def change
    add_column :messages, :wa_message_id, :string # Whapi's message id, so a re-sent webhook isn't saved twice
    add_column :messages, :kind, :string, default: "text", null: false # text / image / video / audio
    add_column :messages, :sent_at, :datetime # when it was sent on WhatsApp (Whapi's `timestamp`)
    add_index :messages, :wa_message_id, unique: true
  end
end
