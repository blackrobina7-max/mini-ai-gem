require "rails_helper"

RSpec.describe AiWidget::Conversation, type: :model do
  it "is valid with only an identity_key (tenant_key is optional)" do
    conversation = described_class.new(identity_key: "user-1")

    expect(conversation).to be_valid
  end

  it "is invalid without an identity_key" do
    conversation = described_class.new(tenant_key: "acme")

    expect(conversation).not_to be_valid
    expect(conversation.errors[:identity_key]).to be_present
  end

  it "destroys its messages when destroyed" do
    conversation = described_class.create!(identity_key: "user-1")
    conversation.messages.create!(role: "user", content: "hi")

    expect { conversation.destroy }.to change(AiWidget::Message, :count).by(-1)
  end

  describe ".for_tenant" do
    it "scopes conversations to the given tenant_key" do
      acme = described_class.create!(identity_key: "user-1", tenant_key: "acme")
      described_class.create!(identity_key: "user-2", tenant_key: "globex")
      described_class.create!(identity_key: "user-3", tenant_key: nil)

      expect(described_class.for_tenant("acme")).to contain_exactly(acme)
    end
  end
end
