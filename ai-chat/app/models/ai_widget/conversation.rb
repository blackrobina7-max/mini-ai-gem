module AiWidget
  class Conversation < ActiveRecord::Base
    self.table_name = "ai_widget_conversations"

    has_many :messages,
      class_name: "AiWidget::Message",
      foreign_key: "conversation_id",
      inverse_of: :conversation,
      dependent: :destroy

    validates :identity_key, presence: true

    scope :for_tenant, ->(tenant_key) { where(tenant_key: tenant_key) }
  end
end
