require "spec_helper"
require "ai_widget"

RSpec.describe AiWidget do
  before do
    AiWidget.reset_configuration!
  end

  describe "defaults when nothing is configured" do
    it "raises a clear error resolving identity without a configured resolver" do
      expect {
        AiWidget.configuration.resolve_identity(:some_request)
      }.to raise_error(AiWidget::ConfigurationError, /identity resolver/i)
    end

    it "resolves tenant as nil, the documented no-op for non-multi-tenant hosts" do
      expect(AiWidget.configuration.resolve_tenant(:some_request)).to be_nil
    end

    it "passes the payload through unchanged, the documented redaction no-op" do
      payload = { message: "hello", user_email: "a@b.com" }

      expect(AiWidget.configuration.redact(payload)).to equal(payload)
    end

    it "raises a clear error running an unregistered action" do
      expect {
        AiWidget.configuration.run_action(:missing, {}, nil)
      }.to raise_error(AiWidget::UnknownActionError, /missing/)
    end
  end

  describe ".configure" do
    it "yields the same configuration object every call" do
      yielded = nil
      AiWidget.configure { |c| yielded = c }

      expect(yielded).to be(AiWidget.configuration)
    end

    it "lets the host app supply an identity_resolver" do
      identity = { id: 42 }
      AiWidget.configure { |c| c.identity_resolver = ->(_request) { identity } }

      expect(AiWidget.configuration.resolve_identity(:some_request)).to eq(identity)
    end

    it "lets the host app supply a tenant_resolver" do
      AiWidget.configure { |c| c.tenant_resolver = ->(_request) { "acme" } }

      expect(AiWidget.configuration.resolve_tenant(:some_request)).to eq("acme")
    end

    it "lets the host app supply redact_before_send" do
      AiWidget.configure { |c| c.redact_before_send = ->(payload) { payload.except(:secret) } }

      expect(AiWidget.configuration.redact(secret: "shh", ok: 1)).to eq(ok: 1)
    end
  end

  describe ".register_action" do
    it "registers and runs a named action with params and identity" do
      AiWidget.register_action(:greet) { |params, identity| "hi #{params[:name]} (#{identity})" }

      result = AiWidget.configuration.run_action(:greet, { name: "Ada" }, "user-1")

      expect(result).to eq("hi Ada (user-1)")
    end

    it "raises ArgumentError when registered without a block" do
      expect {
        AiWidget.configuration.register_action(:no_block)
      }.to raise_error(ArgumentError, /block/)
    end

    it "reports whether an action is registered" do
      expect(AiWidget.configuration.registered_action?(:greet)).to be(false)

      AiWidget.register_action(:greet) { |*_args| "hi" }

      expect(AiWidget.configuration.registered_action?(:greet)).to be(true)
    end
  end
end
