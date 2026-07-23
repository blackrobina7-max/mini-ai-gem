module AiWidget
  class AuditLog < ActiveRecord::Base
    self.table_name = "ai_widget_audit_logs"

    validates :identity_key, presence: true
    validates :action_name, presence: true

    scope :for_tenant, ->(tenant_key) { where(tenant_key: tenant_key) }
  end
end
