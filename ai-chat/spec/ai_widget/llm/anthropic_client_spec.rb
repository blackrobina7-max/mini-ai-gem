require "spec_helper"
require "anthropic"
require "ai_widget/llm/anthropic_client"

RSpec.describe AiWidget::LLM::AnthropicClient do
  # Stand-ins for the real anthropic gem's response shape - duck-typed on
  # exactly the two methods AnthropicClient reads (.type, .input) so these
  # specs never touch the network or the real SDK's model classes.
  FakeToolUseBlock = Struct.new(:type, :input)
  FakeMessage = Struct.new(:content)

  let(:fake_messages_resource) { instance_double("Anthropic::Resources::Messages") }
  let(:fake_client) { instance_double("Anthropic::Client", messages: fake_messages_resource) }

  it "forces the resolve_intent tool via tool_choice and parses its input" do
    tool_use = FakeToolUseBlock.new(:tool_use, { "action" => "navigate", "params" => { "to" => "/billing" } })
    allow(fake_messages_resource).to receive(:create).and_return(FakeMessage.new([ tool_use ]))

    client = described_class.new(client: fake_client)
    result = client.call(prompt: "take me to billing", context: { page: "dashboard" })

    expect(fake_messages_resource).to have_received(:create).with(
      hash_including(
        model: AiWidget::LLM::AnthropicClient::DEFAULT_MODEL,
        tool_choice: { type: "tool", name: "resolve_intent" },
        tools: [ AiWidget::LLM::AnthropicClient::RESOLVE_INTENT_TOOL ]
      )
    )
    expect(result).to eq(action: "navigate", params: { "to" => "/billing" })
  end

  it "includes the prompt and context in the outgoing message" do
    tool_use = FakeToolUseBlock.new(:tool_use, { "action" => "noop", "params" => {} })
    allow(fake_messages_resource).to receive(:create).and_return(FakeMessage.new([ tool_use ]))

    described_class.new(client: fake_client).call(prompt: "hello there", context: { page: "home" })

    expect(fake_messages_resource).to have_received(:create) do |params|
      content = params[:messages].first[:content]
      expect(content).to include("hello there")
      expect(content).to include('"page":"home"')
    end
  end

  it "raises a clear error when the response has no tool_use block" do
    allow(fake_messages_resource).to receive(:create).and_return(FakeMessage.new([]))

    client = described_class.new(client: fake_client)

    expect { client.call(prompt: "hello") }.to raise_error(/resolve_intent tool call/)
  end

  it "accepts a custom model" do
    tool_use = FakeToolUseBlock.new(:tool_use, { "action" => "noop", "params" => {} })
    allow(fake_messages_resource).to receive(:create).and_return(FakeMessage.new([ tool_use ]))

    described_class.new(client: fake_client, model: "claude-haiku-4-5").call(prompt: "hi")

    expect(fake_messages_resource).to have_received(:create).with(
      hash_including(model: "claude-haiku-4-5")
    )
  end
end
