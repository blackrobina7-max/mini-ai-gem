require "rails_helper"

# Proves the engine is safe to mount with NO AiWidget.configure call at all -
# every AiWidget.configure { |c| ... } block anywhere else in this suite is
# reset away here. This is what a host app gets on day one, before they've
# wired up identity/tenant resolvers or registered a single action.
RSpec.describe "a host app that never calls AiWidget.configure", type: :request do
  before do
    AiWidget.reset_configuration!
  end

  after do
    AiWidget.reset_configuration!
  end

  it "renders the chat widget on a normal page with no configuration at all" do
    get root_path

    expect(response).to have_http_status(:ok)
    expect(response.body).to include('data-ai-widget')
    expect(response.body).to include("data-ai-widget-form")
    expect(response.body).to include("data-ai-widget-endpoint=")
  end

  it "rejects a chat message gracefully instead of crashing (no actions are registered yet)" do
    post "/ai-chat/messages",
      params: { message: "hello, are you there?" }.to_json,
      headers: { "Content-Type" => "application/json" }

    # Whatever step in the pipeline it fails at first (no identity_resolver
    # is configured either, by the same "no unsafe default" design), the
    # request must come back as a well-formed, non-2xx JSON response - never
    # a raw 500 error page, and never the request just hanging or crashing
    # the process.
    expect(response).not_to have_http_status(:ok)
    expect(response.content_type).to match(%r{application/json})

    body = JSON.parse(response.body)
    expect(body).to have_key("error")
    expect(body["error"]).to be_a(String)
  end

  it "never leaks internal exception details (class names, messages, backtraces) to the client" do
    post "/ai-chat/messages",
      params: { message: "do something" }.to_json,
      headers: { "Content-Type" => "application/json" }

    expect(response.body).not_to match(/ConfigurationError/)
    expect(response.body).not_to match(/NotConfiguredError/)
    expect(response.body).not_to match(/\.rb:\d+/) # no backtrace lines
    expect(response.body).not_to include("AiWidget.configure")
  end

  it "does not write an audit log entry when nothing was ever attempted end-to-end" do
    # No action can ever be attempted without a resolved identity, so a
    # completely unconfigured host produces no audit trail noise either.
    expect {
      post "/ai-chat/messages",
        params: { message: "hello" }.to_json,
        headers: { "Content-Type" => "application/json" }
    }.not_to change(AiWidget::AuditLog, :count)
  end
end
