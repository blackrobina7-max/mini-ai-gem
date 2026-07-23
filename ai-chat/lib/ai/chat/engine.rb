module Ai
  module Chat
    class Engine < ::Rails::Engine
      isolate_namespace Ai::Chat
      engine_name "ai_widget"

      # Make ai_widget_tag available in host app views regardless of the
      # host's config.action_controller.include_all_helpers setting.
      initializer "ai_widget.helpers" do
        ActiveSupport.on_load(:action_controller) do
          helper AiWidget::WidgetHelper
        end
      end
    end
  end
end
