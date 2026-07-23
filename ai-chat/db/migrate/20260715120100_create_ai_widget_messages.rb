class CreateAiWidgetMessages < ActiveRecord::Migration[6.1]
  def change
    create_table :ai_widget_messages do |t|
      # Belongs to this engine's own ai_widget_conversations table only -
      # never a foreign key into a host app table.
      t.references :conversation, null: false,
        foreign_key: { to_table: :ai_widget_conversations }
      t.string :role, null: false
      t.text :content

      t.datetime :created_at, null: false
    end
  end
end
