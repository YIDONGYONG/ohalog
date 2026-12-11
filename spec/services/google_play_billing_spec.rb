require "rails_helper"

RSpec.describe GooglePlayBilling do
  subject(:billing) { described_class.new }

  before { allow(described_class).to receive(:configured?).and_return(true) }

  def response_with(state:, product: "premium_monthly", expires: 1.month.from_now)
    { "subscriptionState" => state, "acknowledgementState" => "ACKNOWLEDGEMENT_STATE_PENDING",
      "lineItems" => [ { "productId" => product, "expiryTime" => expires.utc.iso8601 } ] }
  end

  def fetch(data)
    allow(billing).to receive(:get).and_return(data)
    billing.fetch("token-1")
  end

  it "有効な定期購入を読み取る" do
    result = fetch(response_with(state: "SUBSCRIPTION_STATE_ACTIVE"))
    expect(result.plan).to eq "monthly"
    expect(result.needs_acknowledgement).to be true
  end

  it "解約済みでも、期限までは有効" do
    expect(fetch(response_with(state: "SUBSCRIPTION_STATE_CANCELED"))).to be_present
  end

  it "支払い待ち・期限切れ・知らない商品は、認めない" do
    expect(fetch(response_with(state: "SUBSCRIPTION_STATE_PENDING"))).to be_nil
    expect(fetch(response_with(state: "SUBSCRIPTION_STATE_ACTIVE", expires: 1.day.ago))).to be_nil
    expect(fetch(response_with(state: "SUBSCRIPTION_STATE_ACTIVE", product: "something_else"))).to be_nil
  end

  it "URL を壊す文字を含む値は、問い合わせない" do
    allow(billing).to receive(:get)
    expect(billing.fetch("../../other?x=1")).to be_nil
    expect(billing).not_to have_received(:get)
  end
end
