require "ai_widget/llm/anthropic_client"

module AiWidget
  # Raised when a host-supplied resolver is required to answer a question
  # (e.g. "who is asking?") but the host app never configured one. Silently
  # defaulting to an anonymous/nil identity would be unsafe, so this fails
  # loudly instead.
  class ConfigurationError < StandardError; end

  # Raised when an action name has no registered handler.
  class UnknownActionError < StandardError; end

  class Configuration
    attr_accessor :identity_resolver, :tenant_resolver, :redact_before_send, :llm_client

    def initialize
      @identity_resolver = nil
      @tenant_resolver = ->(_request) { nil }
      @redact_before_send = ->(payload) { payload }
      @llm_client = LLM::AnthropicClient.new
      @actions = {}
    end

    # Resolves "who is asking" for a request-like object supplied by the host
    # app. There is no safe default here: raises AiWidget::ConfigurationError
    # unless the host has configured c.identity_resolver.
    def resolve_identity(request)
      unless @identity_resolver
        raise ConfigurationError,
          "no identity resolver configured. Set one with " \
          "AiWidget.configure { |c| c.identity_resolver = ->(request) { ... } }"
      end

      @identity_resolver.call(request)
    end

    # Resolves the tenant/account key for a request-like object. Returns nil
    # (documented no-op) unless the host app configures c.tenant_resolver,
    # which is the correct behavior for hosts that aren't multi-tenant.
    def resolve_tenant(request)
      @tenant_resolver.call(request)
    end

    # Applies host-supplied redaction to a payload before it is sent to an
    # LLM. Returns the payload unchanged (documented no-op) unless the host
    # app configures c.redact_before_send.
    def redact(payload)
      @redact_before_send.call(payload)
    end

    def register_action(name, &block)
      raise ArgumentError, "register_action requires a block" unless block

      @actions[name.to_sym] = block
    end

    def registered_action?(name)
      return false if name.nil?

      @actions.key?(name.to_sym)
    end

    # Names of every action registered via AiWidget.register_action. Useful
    # for telling an LLM what it's allowed to ask for.
    def registered_action_names
      @actions.keys
    end

    def run_action(name, params, identity)
      action = @actions[name.to_sym]
      raise UnknownActionError, "no action registered for #{name.inspect}" unless action

      action.call(params, identity)
    end
  end
end
