require "rails_helper"

RSpec.describe AnthropicClient do
  subject(:client) { described_class.new }

  before { allow(client).to receive(:configured?).and_return(true) }

  def reply(data)
    response = Net::HTTPOK.new("1.1", "200", "OK")
    allow(response).to receive(:body).and_return(data.to_json)
    allow(client).to receive(:post).and_return(response)
    client.complete(system: "s", user: "u")
  end

  it "考えた内容のブロックが先にあっても、文章を取り出す" do
    expect(reply(content: [ { type: "thinking", thinking: "" }, { type: "text", text: "こんにちは" } ])).to eq "こんにちは"
  end

  it "断られた返答や、途中で切れた返答は使わない" do
    expect(reply(stop_reason: "refusal", content: [])).to be_nil
    expect(reply(stop_reason: "max_tokens", content: [ { type: "text", text: "途中" } ])).to be_nil
  end
end
