require "rails_helper"

RSpec.describe GoogleOauth do
  let(:now) { Time.current }
  let(:valid_claims) do
    { "iss" => "https://accounts.google.com", "aud" => "client-1", "exp" => now.to_i + 600, "nonce" => "n1",
      "sub" => "g-123", "email" => "taro@example.com", "email_verified" => true, "family_name" => "山田", "given_name" => "太郎" }
  end

  def id_token(claims) = "header.#{[ claims.to_json ].pack("m0").tr("+/", "-_").delete("=")}.signature"

  def exchange(claims = valid_claims, body: { id_token: id_token(claims) }.to_json)
    described_class.new(client_id: "client-1", client_secret: "test-secret", http: ->(_uri, _form) { body })
                   .claims(code: "abc", redirect_uri: "http://localhost/cb", code_verifier: "v", nonce: "n1", now: now)
  end

  it "正しい ID トークンから、本人の情報を返す" do
    expect(exchange).to include("sub" => "g-123", "email" => "taro@example.com", "family_name" => "山田")
  end

  it "宛先・発行元・期限・nonce・メール確認のどれかが違えば、使わない" do
    [ { "aud" => "other" }, { "iss" => "https://evil.example" }, { "exp" => now.to_i - 1 }, { "nonce" => "x" }, { "email_verified" => false }, { "sub" => "" } ].each do |wrong|
      expect(exchange(valid_claims.merge(wrong))).to be_nil, wrong.inspect
    end
  end

  it "通信の失敗や壊れた応答は nil" do
    [ nil, "not json", "{}", { id_token: "broken" }.to_json ].each { |body| expect(exchange(body: body)).to be_nil, body.inspect }
  end

  it "鍵がなければ設定されていないとみなす" do
    expect(described_class.new(client_id: nil, client_secret: nil)).not_to be_configured
  end

  it "同意画面の URL に、state・nonce・PKCE を入れる" do
    url = described_class.new(client_id: "client-1", client_secret: "test-secret").authorize_url(redirect_uri: "http://localhost/cb", state: "s1", nonce: "n1", code_verifier: "v")
    expect(url).to start_with(GoogleOauth::AUTHORIZE_URL).and include("state=s1", "nonce=n1", "code_challenge_method=S256")
    expect(url).not_to include("test-secret")
  end
end
