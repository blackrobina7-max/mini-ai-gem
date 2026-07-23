require "spec_helper"
require "ai_widget/llm/gemini_client"

RSpec.describe AiWidget::LLM::GeminiClient do
  let(:fake_http) do
    instance_double(Net::HTTP).tap { |http| allow(http).to receive(:use_ssl=) }
  end

  def success_response(body_hash)
    response = Net::HTTPOK.new("1.1", "200", "OK")
    allow(response).to receive(:body).and_return(body_hash.to_json)
    response
  end

  def error_response(code, body_hash)
    response = Net::HTTPBadRequest.new("1.1", code.to_s, "Bad Request")
    allow(response).to receive(:body).and_return(body_hash.to_json)
    response
  end

  before do
    allow(Net::HTTP).to receive(:new).and_return(fake_http)
  end

  it "forces the resolve_intent function call via toolConfig and parses its args" do
    body = {
      candidates: [
        { content: { parts: [ { functionCall: { name: "resolve_intent", args: { action: "navigate", params: { to: "/billing" } } } } ] } }
      ]
    }
    allow(fake_http).to receive(:request).and_return(success_response(body))
    ENV["GEMINI_API_KEY"] = "test-key"

    client = described_class.new
    result = client.call(prompt: "take me to billing", context: { page: "dashboard" })

    expect(fake_http).to have_received(:request) do |request|
      expect(request["x-goog-api-key"]).to eq("test-key")
      parsed = JSON.parse(request.body)
      expect(parsed["toolConfig"]).to eq(
        "functionCallingConfig" => { "mode" => "ANY", "allowedFunctionNames" => [ "resolve_intent" ] }
      )
      expect(parsed["tools"].first["functionDeclarations"].first["name"]).to eq("resolve_intent")
    end
    expect(result).to eq(action: "navigate", params: { "to" => "/billing" })
  ensure
    ENV.delete("GEMINI_API_KEY")
  end

  it "includes the prompt and context in the request body" do
    body = { candidates: [ { content: { parts: [ { functionCall: { name: "resolve_intent", args: { action: "noop", params: {} } } } ] } } ] }
    allow(fake_http).to receive(:request).and_return(success_response(body))

    described_class.new(api_key: "k").call(prompt: "hello there", context: { page: "home" })

    expect(fake_http).to have_received(:request) do |request|
      parsed = JSON.parse(request.body)
      text = parsed["contents"].first["parts"].first["text"]
      expect(text).to include("hello there")
      expect(text).to include('"page":"home"')
    end
  end

  it "raises a clear error when the response has no functionCall" do
    allow(fake_http).to receive(:request).and_return(success_response(candidates: [ { content: { parts: [] } } ]))

    client = described_class.new(api_key: "k")

    expect { client.call(prompt: "hi") }.to raise_error(/resolve_intent function call/)
  end

  it "raises a clear error when Gemini returns a non-success response" do
    allow(fake_http).to receive(:request).and_return(error_response(400, error: { message: "bad request from gemini" }))

    client = described_class.new(api_key: "k")

    expect { client.call(prompt: "hi") }.to raise_error(/bad request from gemini/)
  end

  it "raises a clear error when no API key is configured" do
    client = described_class.new

    expect { client.call(prompt: "hi") }.to raise_error(/no Gemini API key configured/)
  end

  it "accepts a custom model, reflected in the request path" do
    body = { candidates: [ { content: { parts: [ { functionCall: { name: "resolve_intent", args: { action: "noop", params: {} } } } ] } } ] }
    allow(fake_http).to receive(:request).and_return(success_response(body))

    described_class.new(api_key: "k", model: "gemini-3.0-flash").call(prompt: "hi")

    expect(fake_http).to have_received(:request) do |request|
      expect(request.path).to include("gemini-3.0-flash:generateContent")
    end
  end
end
