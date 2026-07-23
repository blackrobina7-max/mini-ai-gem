module AiWidget
  # Resolves a user prompt + structured context (available actions, current
  # page info, etc.) into a structured intent: {action: "...", params: {...}}.
  #
  # The LLM client is fully pluggable via
  # AiWidget.configure { |c| c.llm_client = ... } - this class only depends on
  # the client responding to #call(payload) and returning {action:, params:}.
  # It never assumes Anthropic (or any other provider) is behind it.
  class IntentResolver
    class NotConfiguredError < StandardError; end

    def initialize(llm_client: AiWidget.configuration.llm_client)
      @llm_client = llm_client
    end

    def resolve(prompt:, context: {})
      unless @llm_client
        raise NotConfiguredError,
          "no llm_client configured. Set one with " \
          "AiWidget.configure { |c| c.llm_client = ->(payload) { ... } }"
      end

      payload = AiWidget.configuration.redact({ prompt: prompt, context: context })
      result = @llm_client.call(payload)

      {
        action: result[:action] || result["action"],
        params: result[:params] || result["params"] || {}
      }
    end
  end
end
