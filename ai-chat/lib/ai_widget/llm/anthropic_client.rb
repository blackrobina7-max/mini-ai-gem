require "json"

module AiWidget
  module LLM
    # Default AiWidget.configuration.llm_client. Calls the Anthropic Messages
    # API with a single forced tool call to get back a structured intent
    # ({action:, params:}) instead of parsing free-form text.
    #
    # Swap this out entirely via
    # AiWidget.configure { |c| c.llm_client = ->(payload) { ... } } - anything
    # responding to #call(payload) works. Nothing outside this class knows or
    # cares that the default happens to talk to Anthropic.
    class AnthropicClient
      DEFAULT_MODEL = "claude-opus-4-8"

      RESOLVE_INTENT_TOOL = {
        name: "resolve_intent",
        description: "Resolve the user's message into a single structured intent " \
          "the host application can act on.",
        input_schema: {
          type: "object",
          properties: {
            action: { type: "string", description: "The action to perform" },
            params: { type: "object", description: "Parameters for the action" }
          },
          required: [ "action", "params" ]
        }
      }.freeze

      def initialize(api_key: nil, model: DEFAULT_MODEL, client: nil)
        @api_key = api_key
        @model = model
        @client = client
      end

      def call(payload)
        response = client.messages.create(
          model: @model,
          max_tokens: 1024,
          tools: [ RESOLVE_INTENT_TOOL ],
          tool_choice: { type: "tool", name: "resolve_intent" },
          messages: [ { role: "user", content: prompt_for(payload) } ]
        )

        tool_use = Array(response.content).find { |block| block.type == :tool_use }
        unless tool_use
          raise "Anthropic response did not include the expected resolve_intent tool call"
        end

        input = tool_use.input
        {
          action: input[:action] || input["action"],
          params: input[:params] || input["params"] || {}
        }
      end

      private

      def client
        @client ||= begin
          require "anthropic"
          Anthropic::Client.new(api_key: @api_key)
        rescue LoadError
          raise LoadError,
            "the \"anthropic\" gem is not available. Add it to your Gemfile to use " \
            "the default AiWidget::LLM::AnthropicClient, or configure a different " \
            "AiWidget.configure { |c| c.llm_client = ... }."
        end
      end

      def prompt_for(payload)
        prompt = payload[:prompt] || payload["prompt"]
        context = payload[:context] || payload["context"] || {}

        "User message: #{prompt}\n\nContext: #{context.to_json}"
      end
    end
  end
end
