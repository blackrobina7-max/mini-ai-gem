require "rails_helper"

RSpec.describe AiWidget::WidgetHelper, type: :helper do
  describe "#ai_widget_tag" do
    it "renders a container with the mounted endpoint and default id" do
      html = helper.ai_widget_tag

      expect(html).to include('id="ai-widget"')
      expect(html).to include('data-ai-widget-endpoint="/ai-chat/messages"')
    end

    it "accepts a custom container_id" do
      html = helper.ai_widget_tag(container_id: "support-chat")

      expect(html).to include('id="support-chat"')
      expect(html).to include('for="support-chat-input"')
    end

    it "inlines the widget script and styles so no asset pipeline is required" do
      html = helper.ai_widget_tag

      expect(html).to include("<script")
      expect(html).to include("data-ai-widget-form")
      expect(html).to include("<style")
      expect(html).to include(".ai-widget__messages")
    end

    it "never references an external URL in the inlined script" do
      expect(AiWidget::WidgetHelper::SCRIPT).not_to match(%r{https?://})
    end
  end
end
