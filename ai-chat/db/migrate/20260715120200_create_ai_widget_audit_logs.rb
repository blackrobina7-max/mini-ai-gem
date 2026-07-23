class CreateAiWidgetAuditLogs < ActiveRecord::Migration[6.1]
  def change
    create_table :ai_widget_audit_logs do |t|
      # Opaque keys from the host's tenant_resolver/identity_resolver. Never
      # foreign keys into a host app table.
      t.string :tenant_key
      t.string :identity_key, null: false
      t.string :action_name, null: false

      # jsonb is Postgres-only; fall back to the portable json type on any
      # other adapter (e.g. the dummy app's sqlite3).
      if json_column_type == :jsonb
        t.jsonb :params
        t.jsonb :result
      else
        t.json :params
        t.json :result
      end

      t.datetime :created_at, null: false
    end

    add_index :ai_widget_audit_logs, :tenant_key
    add_index :ai_widget_audit_logs, :identity_key
  end

  private

  def json_column_type
    connection.adapter_name.downcase.include?("postgres") ? :jsonb : :json
  end
end
