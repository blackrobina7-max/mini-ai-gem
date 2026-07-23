require "rails_helper"

RSpec.describe AiWidget::Message, type: :model do
  it "is valid with an allowed role" do
    conversation = AiWidget::Conversation.create!(identity_key: "user-1")
    message = conversation.messages.new(role: "user", content: "hi")

    expect(message).to be_valid
  end

  it "is invalid with a role other than user/assistant" do
    conversation = AiWidget::Conversation.create!(identity_key: "user-1")
    message = conversation.messages.new(role: "system", content: "hi")

    expect(message).not_to be_valid
    expect(message.errors[:role]).to be_present
  end

  it "requires a conversation" do
    message = described_class.new(role: "user", content: "hi")

    expect(message).not_to be_valid
    expect(message.errors[:conversation]).to be_present
  end

  describe ".for_tenant" do
    it "scopes messages through their conversation's tenant_key" do
      acme_convo = AiWidget::Conversation.create!(identity_key: "user-1", tenant_key: "acme")
      globex_convo = AiWidget::Conversation.create!(identity_key: "user-2", tenant_key: "globex")
      acme_message = acme_convo.messages.create!(role: "user", content: "hi")
      globex_convo.messages.create!(role: "user", content: "hi")

      expect(described_class.for_tenant("acme")).to contain_exactly(acme_message)
    end
  end
end
