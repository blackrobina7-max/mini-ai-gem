require "json"
require "net/http"
require "uri"

module AiWidget
  module LLM
    # Alternative AiWidget.configuration.llm_client backed by Google's Gemini
    # API instead of Anthropic:
    #
    #   AiWidget.configure { |c| c.llm_client = AiWidget::LLM::GeminiClient.new }
    #
    # Uses plain Net::HTTP - there is no official Google-maintained Ruby SDK
    # for the Gemini API to prefer instead, and this matches how Gemini's own
    # reference integrations call it (raw REST, no client library).
    #
    # Reads the API key from ENV["GEMINI_API_KEY"] (or an explicit api_key:)
    # only when #call actually runs - never hardcode a key here or anywhere
    # else; it belongs in the host app's own environment/secrets.
    class GeminiClient
      DEFAULT_MODEL = "gemini-2.5-flash"
      ENDPOINT = "https://generativelanguage.googleapis.com/v1beta/models/%s:generateContent"

      RESOLVE_INTENT_FUNCTION = {
        name: "resolve_intent",
        description: "Resolve the user's message into a single structured intent " \
          "the host application can act on.",
        parameters: {
          type: "object",
          properties: {
            action: { type: "string", description: "The action to perform" },
            params: { type: "object", description: "Parameters for the action" }
          },
          required: [ "action", "params" ]
        }
      }.freeze

      def initialize(api_key: nil, model: DEFAULT_MODEL)
        @api_key = api_key
        @model = model
      end

      def call(payload)
        data = post(request_body_for(payload))
        function_call = extract_function_call(data)
        args = function_call["args"] || {}

        {
          action: args["action"],
          params: args["params"] || {}
        }
      end

      private

      def api_key
        @api_key || ENV["GEMINI_API_KEY"] ||
          raise("no Gemini API key configured. Set ENV[\"GEMINI_API_KEY\"], pass " \
            "api_key: to AiWidget::LLM::GeminiClient.new, or configure a different " \
            "AiWidget.configure { |c| c.llm_client = ... }.")
      end

      def request_body_for(payload)
        {
          contents: [ { role: "user", parts: [ { text: prompt_for(payload) } ] } ],
          tools: [ { functionDeclarations: [ RESOLVE_INTENT_FUNCTION ] } ],
          toolConfig: {
            functionCallingConfig: { mode: "ANY", allowedFunctionNames: [ "resolve_intent" ] }
          }
        }.to_json
      end

      def post(body)
        uri = URI(format(ENDPOINT, @model))
        http = Net::HTTP.new(uri.host, uri.port)
        http.use_ssl = true

        request = Net::HTTP::Post.new(uri)
        request["Content-Type"] = "application/json"
        request["x-goog-api-key"] = api_key
        request.body = body

        response = http.request(request)
        data = JSON.parse(response.body)

        unless response.is_a?(Net::HTTPSuccess)
          message = data.dig("error", "message") || "Gemini request failed (#{response.code})"
          raise message
        end

        data
      end

      def extract_function_call(data)
        parts = data.dig("candidates", 0, "content", "parts") || []
        function_call = parts.find { |part| part["functionCall"] }&.fetch("functionCall")

        function_call || raise("Gemini response did not include the expected resolve_intent function call")
      end

      def prompt_for(payload)
        prompt = payload[:prompt] || payload["prompt"]
        context = payload[:context] || payload["context"] || {}

        "User message: #{prompt}\n\nContext: #{context.to_json}"
      end
    end
  end
end
