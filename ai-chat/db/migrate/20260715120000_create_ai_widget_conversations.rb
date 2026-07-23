class CreateAiWidgetConversations < ActiveRecord::Migration[6.1]
  def change
    create_table :ai_widget_conversations do |t|
      # Opaque key from the host's tenant_resolver. Nullable for hosts that
      # aren't multi-tenant. Never a foreign key into a host app table.
      t.string :tenant_key
      # Opaque key from the host's identity_resolver.
      t.string :identity_key, null: false

      t.datetime :created_at, null: false
    end

    add_index :ai_widget_conversations, :tenant_key
    add_index :ai_widget_conversations, :identity_key
  end
end
