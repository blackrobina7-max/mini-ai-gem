module AiWidget
  class Message < ActiveRecord::Base
    self.table_name = "ai_widget_messages"

    ROLES = %w[user assistant].freeze

    belongs_to :conversation,
      class_name: "AiWidget::Conversation",
      inverse_of: :messages

    validates :role, presence: true, inclusion: { in: ROLES }

    scope :for_tenant, ->(tenant_key) {
      joins(:conversation).where(ai_widget_conversations: { tenant_key: tenant_key })
    }
  end
end
