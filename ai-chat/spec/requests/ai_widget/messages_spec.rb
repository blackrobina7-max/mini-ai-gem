require "rails_helper"

RSpec.describe "POST /ai-chat/messages", type: :request do
  let(:identity) { { id: "user-1" } }

  before do
    AiWidget.reset_configuration!
  end

  after do
    AiWidget.reset_configuration!
  end

  def configure_resolvers!(tenant_key: "acme")
    AiWidget.configure do |c|
      c.identity_resolver = ->(_request) { identity }
      c.tenant_resolver = ->(_request) { tenant_key }
    end
  end

  def stub_llm_client!(action:, params: {}, captured: nil)
    AiWidget.configure do |c|
      c.llm_client = lambda { |payload|
        captured&.call(payload)
        { action: action, params: params }
      }
    end
  end

  def post_message(text)
    post "/ai-chat/messages",
      params: { message: text }.to_json,
      headers: { "Content-Type" => "application/json" }
  end

  it "executes the handler for a valid registered action and returns its result" do
    configure_resolvers!
    handler_calls = []
    AiWidget.register_action(:navigate) do |params, id|
      handler_calls << [ params, id ]
      { redirect_url: params[:to] }
    end
    stub_llm_client!(action: "navigate", params: { to: "/billing" })

    post_message("take me to billing")

    expect(response).to have_http_status(:ok)
    body = JSON.parse(response.body)
    expect(body["action"]).to eq("navigate")
    expect(body["result"]).to eq("redirect_url" => "/billing")
    expect(handler_calls).to eq([ [ { to: "/billing" }, { id: "user-1" } ] ])
  end

  it "rejects an action that was never registered via AiWidget.register_action" do
    configure_resolvers!
    stub_llm_client!(action: "delete_everything", params: {})

    post_message("delete everything")

    expect(response).to have_http_status(422)
    expect(JSON.parse(response.body)).to have_key("error")
  end

  it "threads identity and tenant resolution through to the handler and LLM context" do
    configure_resolvers!(tenant_key: "acme-corp")
    received_identity = nil
    AiWidget.register_action(:whoami) do |_params, id|
      received_identity = id
      { ok: true }
    end
    captured_payload = nil
    stub_llm_client!(action: "whoami", params: {}, captured: ->(payload) { captured_payload = payload })

    post_message("who am i")

    expect(response).to have_http_status(:ok)
    expect(received_identity).to eq(identity)
    expect(captured_payload[:context][:tenant_key]).to eq("acme-corp")
  end

  it "does not leak handler exception details to the client" do
    configure_resolvers!
    AiWidget.register_action(:boom) { |_params, _identity| raise "leaked secret: sk-super-secret" }
    stub_llm_client!(action: "boom", params: {})

    post_message("do the thing")

    expect(response).to have_http_status(:internal_server_error)
    expect(response.body).not_to include("leaked secret")
    expect(JSON.parse(response.body)).to have_key("error")
  end

  it "rejects a blank message before ever calling the llm_client" do
    configure_resolvers!
    llm_called = false
    AiWidget.configure { |c| c.llm_client = ->(_payload) { llm_called = true } }

    post_message("")

    expect(response).to have_http_status(:bad_request)
    expect(llm_called).to be(false)
  end

  describe "audit logging" do
    it "writes an audit log row for a successful action" do
      configure_resolvers!(tenant_key: "acme-corp")
      AiWidget.register_action(:navigate) { |params, _id| { redirect_url: params[:to] } }
      stub_llm_client!(action: "navigate", params: { to: "/billing" })

      expect { post_message("take me to billing") }.to change(AiWidget::AuditLog, :count).by(1)

      log = AiWidget::AuditLog.last
      expect(log.tenant_key).to eq("acme-corp")
      expect(log.identity_key).to eq("user-1")
      expect(log.action_name).to eq("navigate")
      expect(log.params).to eq("to" => "/billing")
      expect(log.result).to eq("redirect_url" => "/billing")
    end

    it "writes an audit log row for a rejected (unregistered) action" do
      configure_resolvers!
      stub_llm_client!(action: "delete_everything", params: { scope: "all" })

      expect { post_message("delete everything") }.to change(AiWidget::AuditLog, :count).by(1)

      log = AiWidget::AuditLog.last
      expect(log.action_name).to eq("delete_everything")
      expect(log.params).to eq("scope" => "all")
      expect(log.result).to eq("error" => "action not registered")
    end

    it "still writes an audit log row when the handler raises" do
      configure_resolvers!(tenant_key: "acme-corp")
      AiWidget.register_action(:boom) { |_params, _identity| raise "leaked secret: sk-super-secret" }
      stub_llm_client!(action: "boom", params: { foo: "bar" })

      expect { post_message("do the thing") }.to change(AiWidget::AuditLog, :count).by(1)

      expect(response).to have_http_status(:internal_server_error)

      log = AiWidget::AuditLog.last
      expect(log.tenant_key).to eq("acme-corp")
      expect(log.identity_key).to eq("user-1")
      expect(log.action_name).to eq("boom")
      expect(log.params).to eq("foo" => "bar")
      expect(log.result).to eq("error" => "RuntimeError: leaked secret: sk-super-secret")
    end

    it "does not write an audit log row for a blank message (no action was ever attempted)" do
      configure_resolvers!

      expect { post_message("") }.not_to change(AiWidget::AuditLog, :count)
    end
  end
end
