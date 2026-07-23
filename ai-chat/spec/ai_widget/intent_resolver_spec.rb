require "spec_helper"
require "ai_widget"

RSpec.describe AiWidget::IntentResolver do
  before do
    AiWidget.reset_configuration!
  end

  it "raises a clear error when no llm_client is configured" do
    AiWidget.configure { |c| c.llm_client = nil }

    expect {
      described_class.new.resolve(prompt: "go to settings")
    }.to raise_error(AiWidget::IntentResolver::NotConfiguredError, /llm_client/)
  end

  it "redacts the payload before handing it to the llm_client" do
    seen_payload = nil
    AiWidget.configure do |c|
      c.redact_before_send = ->(payload) { payload.merge(prompt: "[REDACTED]") }
      c.llm_client = lambda { |payload|
        seen_payload = payload
        { action: "noop", params: {} }
      }
    end

    described_class.new.resolve(prompt: "my email is a@b.com", context: { page: "billing" })

    expect(seen_payload).to eq(prompt: "[REDACTED]", context: { page: "billing" })
  end

  it "passes prompt and context through to the configured llm_client" do
    seen_payload = nil
    AiWidget.configure do |c|
      c.llm_client = lambda { |payload|
        seen_payload = payload
        { action: "navigate", params: { to: "/billing" } }
      }
    end

    result = described_class.new.resolve(
      prompt: "take me to billing",
      context: { available_actions: %w[navigate open_ticket], page: "dashboard" }
    )

    expect(seen_payload).to eq(
      prompt: "take me to billing",
      context: { available_actions: %w[navigate open_ticket], page: "dashboard" }
    )
    expect(result).to eq(action: "navigate", params: { to: "/billing" })
  end

  it "normalizes a string-keyed result from the llm_client" do
    AiWidget.configure do |c|
      c.llm_client = ->(_payload) { { "action" => "navigate", "params" => { "to" => "/billing" } } }
    end

    result = described_class.new.resolve(prompt: "take me to billing")

    expect(result).to eq(action: "navigate", params: { "to" => "/billing" })
  end

  it "defaults params to an empty hash when the client omits them" do
    AiWidget.configure { |c| c.llm_client = ->(_payload) { { action: "noop" } } }

    result = described_class.new.resolve(prompt: "hello")

    expect(result).to eq(action: "noop", params: {})
  end

  it "accepts an explicit llm_client override instead of the configured one" do
    fake_client = ->(_payload) { { action: "explicit", params: {} } }

    result = described_class.new(llm_client: fake_client).resolve(prompt: "hi")

    expect(result).to eq(action: "explicit", params: {})
  end
end
