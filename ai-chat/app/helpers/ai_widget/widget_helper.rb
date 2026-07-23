module AiWidget
  module WidgetHelper
    SCRIPT = File.read(
      File.expand_path("../../assets/javascripts/ai_widget/widget.js", __dir__)
    ).freeze

    STYLE = File.read(
      File.expand_path("../../assets/stylesheets/ai_widget/widget.css", __dir__)
    ).freeze

    # Renders the chat widget's container and its inline script/style. Call
    # this once from the host app's layout, e.g. `<%= ai_widget_tag %>`.
    #
    # The script and style are inlined directly (not served through an asset
    # pipeline) so the widget works the same regardless of whether the host
    # app uses Sprockets, importmap, or something else entirely.
    def ai_widget_tag(container_id: "ai-widget", title: "MagicScript")
      render(
        partial: "ai_widget/widget",
        locals: {
          container_id: container_id,
          title: title,
          endpoint: Ai::Chat::Engine.routes.url_helpers.messages_path,
          script: SCRIPT,
          style: STYLE
        }
      )
    end
  end
end
