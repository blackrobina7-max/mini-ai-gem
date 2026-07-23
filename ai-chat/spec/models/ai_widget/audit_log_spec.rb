require "rails_helper"

RSpec.describe AiWidget::AuditLog, type: :model do
  it "requires identity_key and action_name" do
    log = described_class.new

    expect(log).not_to be_valid
    expect(log.errors[:identity_key]).to be_present
    expect(log.errors[:action_name]).to be_present
  end

  it "is valid with a nil tenant_key (non-multi-tenant hosts)" do
    log = described_class.new(identity_key: "user-1", action_name: "lookup_order")

    expect(log).to be_valid
  end

  it "persists params/result as structured data, round-tripping through reload" do
    log = described_class.create!(
      identity_key: "user-1",
      tenant_key: "acme",
      action_name: "lookup_order",
      params: { "order_id" => 123 },
      result: { "status" => "shipped" }
    )

    expect(log.reload.params).to eq("order_id" => 123)
    expect(log.reload.result).to eq("status" => "shipped")
  end

  describe ".for_tenant" do
    it "scopes audit logs by tenant_key" do
      acme_log = described_class.create!(identity_key: "u1", tenant_key: "acme", action_name: "a")
      described_class.create!(identity_key: "u2", tenant_key: "globex", action_name: "a")

      expect(described_class.for_tenant("acme")).to contain_exactly(acme_log)
    end
  end
end
