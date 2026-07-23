require "rails_helper"

RSpec.describe "ai_widget_tag in a host app layout", type: :request do
  it "renders the widget container, endpoint, script, and style on a normal host page" do
    get root_path

    expect(response).to have_http_status(:ok)
    expect(response.body).to include('id="ai-widget"')
    expect(response.body).to include('data-ai-widget-endpoint="/ai-chat/messages"')
    expect(response.body).to include("data-ai-widget-form")
    expect(response.body).to include(".ai-widget__messages")
  end
end
