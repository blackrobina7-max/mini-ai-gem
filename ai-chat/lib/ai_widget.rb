require "ai_widget/configuration"
require "ai_widget/intent_resolver"

module AiWidget
  class << self
    def configuration
      @configuration ||= Configuration.new
    end

    def configure
      yield configuration if block_given?
      configuration
    end

    def register_action(name, &block)
      configuration.register_action(name, &block)
    end

    # Test/reload helper: restores every resolver to its no-op default and
    # clears registered actions.
    def reset_configuration!
      @configuration = Configuration.new
    end
  end
end
