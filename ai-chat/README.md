# AiWidget

A mountable Rails engine that adds an AI-powered chat widget to a host application. The widget resolves a user's free-text message into a structured intent (`{action:, params:}`) via a pluggable LLM client, then dispatches to an action your host app explicitly registers - the engine never assumes a specific host model, current user, or LLM provider.

## Installation

Add this line to your application's Gemfile:

```ruby
gem "ai-chat"
```

And then execute:

```bash
$ bundle install
```

Mount the engine in your host app's `config/routes.rb`:

```ruby
mount Ai::Chat::Engine => "/ai-chat"
```

Copy and run the engine's migrations (creates `ai_widget_conversations`, `ai_widget_messages`, and `ai_widget_audit_logs`):

```bash
$ bin/rails ai_widget:install:migrations
$ bin/rails db:migrate
```

Render the widget somewhere in your layout:

```erb
<%= ai_widget_tag %>
```

## Configuration

Configure the engine once, typically in an initializer (`config/initializers/ai_widget.rb`):

```ruby
AiWidget.configure do |c|
  c.identity_resolver = ->(request) { { id: request.session[:user_id] } }
  c.tenant_resolver    = ->(request) { request.session[:account_id] }
  c.redact_before_send = ->(payload) { payload.except(:credit_card) }
end

AiWidget.register_action(:navigate) do |params, identity|
  { redirect_url: params["to"] }
end
```

### `identity_resolver`

`->(request) { ... }` - returns an opaque object/hash identifying "who is asking". Required: there's no safe default, since silently treating every request as anonymous is unsafe. If you never configure it, any attempt to handle a chat message raises `AiWidget::ConfigurationError` (caught internally and returned to the client as a generic error - it never crashes the request).

### `tenant_resolver`

`->(request) { ... }` - returns an opaque tenant/account key, or `nil` if your app isn't multi-tenant. Defaults to a no-op returning `nil`, which is the correct behavior for single-tenant hosts.

### `redact_before_send`

`->(payload) { payload }` - applied to the `{prompt:, context:}` payload before it is ever sent to the LLM client. Use this to strip PII, credentials, or anything else that shouldn't leave your app. Defaults to an identity pass-through (no redaction).

### `register_action`

```ruby
AiWidget.register_action(:name) { |params, identity| ... }
```

Registers a handler for a single action name. This is the *only* way an LLM-resolved intent can actually do anything - any action name the LLM returns that wasn't registered this way is rejected before it ever runs, and every attempt (successful, rejected, or raised) is recorded in `AiWidget::AuditLog`.

### `llm_client`

`->(payload) { {action:, params:} }` - resolves a `{prompt:, context:}` payload (already passed through `redact_before_send`) into a structured intent. Defaults to `AiWidget::LLM::AnthropicClient.new`, which calls the Anthropic Messages API (reads `ANTHROPIC_API_KEY` from the environment) using a forced tool call for structured output. Swap in anything - a different provider, a rules engine, a stub for tests - as long as it responds to `#call(payload)`.

**Using the default client requires adding `gem "anthropic"` to your own Gemfile.** It's intentionally *not* a dependency of this gem - `AnthropicClient` only `require`s it lazily, on first use, so hosts that configure their own `llm_client` never need it installed (the `anthropic` gem itself requires Ruby >= 3.2, which would otherwise force that floor onto every consumer regardless of whether they use the default client).

#### Using Gemini instead of Anthropic

`AiWidget::LLM::GeminiClient` is a drop-in alternative backed by Google's Gemini API. Unlike the Anthropic client, it needs **no extra gem** - it talks to Gemini over plain `Net::HTTP`, since there's no official Ruby SDK to prefer instead.

```ruby
require "ai_widget/llm/gemini_client"

AiWidget.configure do |c|
  c.llm_client = AiWidget::LLM::GeminiClient.new
end
```

Reads the key from `ENV["GEMINI_API_KEY"]` (or pass `api_key:` explicitly) - set it in your own app's environment/credentials, never in code. Defaults to the `gemini-2.5-flash` model; override with `AiWidget::LLM::GeminiClient.new(model: "...")`.

## Minimal usage example

```ruby
# config/initializers/ai_widget.rb
AiWidget.configure do |c|
  c.identity_resolver = ->(request) { { id: request.session[:user_id] } }
end

AiWidget.register_action(:open_billing) do |_params, identity|
  { redirect_url: Rails.application.routes.url_helpers.billing_path }
end
```

```erb
<%# app/views/layouts/application.html.erb %>
<%= ai_widget_tag %>
```

A user typing "take me to billing" in the widget triggers a `POST` to the engine's `messages` endpoint, which resolves the intent, checks `:open_billing` is registered, and returns `{"action": "open_billing", "result": {"redirect_url": "/billing"}}`.

## Development

```bash
$ bundle install
$ bundle exec rspec                              # current Rails version
$ bundle exec appraisal rails-6.1 rspec           # against Rails 6.1
$ bundle exec appraisal rails-7 rspec             # against Rails 7.x
$ bundle exec rubocop
```

## License

The gem is available as open source under the terms of the [MIT License](https://opensource.org/licenses/MIT).
