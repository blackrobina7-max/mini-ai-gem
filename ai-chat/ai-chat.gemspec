require_relative "lib/ai/chat/version"

Gem::Specification.new do |spec|
  spec.name        = "ai-chat"
  spec.version     = Ai::Chat::VERSION
  spec.authors     = [ "Angel Alarcon" ]
  spec.email       = [ "angelalarcon.aa@gmail.com" ]
  spec.summary     = "AI chat capabilities as a mountable Rails engine."
  spec.description = "Ai::Chat is a mountable Rails engine that adds AI-powered chat capabilities to a host application."
  spec.license     = "MIT"
  spec.required_ruby_version = ">= 3.0"

  spec.files = Dir.chdir(File.expand_path(__dir__)) do
    Dir["{app,config,db,lib}/**/*", "MIT-LICENSE", "Rakefile", "README.md"]
  end

  spec.add_dependency "rails", ">= 6.1", "< 8"

  # anthropic is intentionally NOT a runtime dependency here: AiWidget::LLM::AnthropicClient
  # only `require "anthropic"` lazily, on first use, specifically so hosts that configure a
  # different llm_client (or none) never need it installed - the anthropic gem itself
  # requires Ruby >= 3.2, which would otherwise force that floor onto every consumer of this
  # gem regardless of whether they use the default client. Hosts that want the default
  # AnthropicClient must add `gem "anthropic"` to their own Gemfile.
end
