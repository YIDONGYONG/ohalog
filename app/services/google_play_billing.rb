require "net/http"

# Google Play の定期購入が本物かを、Google に問い合わせて確かめる。端末から届いた値だけでは信用しない。
# 環境変数 GOOGLE_PLAY_PACKAGE_NAME と GOOGLE_PLAY_SERVICE_ACCOUNT_JSON がなければ、購入は受け付けない。
class GooglePlayBilling
  API = "https://androidpublisher.googleapis.com/androidpublisher/v3/applications"
  TOKEN_URI = URI("https://oauth2.googleapis.com/token")
  SCOPE = "https://www.googleapis.com/auth/androidpublisher"
  TIMEOUT_SECONDS = 5
  JWT_LIFETIME = 10.minutes
  # 解約していても、期限までは使える
  VALID_STATES = %w[SUBSCRIPTION_STATE_ACTIVE SUBSCRIPTION_STATE_IN_GRACE_PERIOD SUBSCRIPTION_STATE_CANCELED].freeze
  # 端末から届いた値を URL に入れるので、使える文字を限る
  TOKEN_FORMAT = /\A[\w.\-]{1,1000}\z/

  Subscription = Struct.new(:plan, :product_id, :expires_at, :needs_acknowledgement, keyword_init: true)

  def self.configured? = ENV["GOOGLE_PLAY_PACKAGE_NAME"].present? && ENV["GOOGLE_PLAY_SERVICE_ACCOUNT_JSON"].present?

  # 有効な定期購入なら Subscription、そうでなければ nil。通信に失敗したときも nil
  def fetch(token, now: Time.current)
    return nil unless self.class.configured? && token.to_s.match?(TOKEN_FORMAT)

    data = get("#{API}/#{package}/purchases/subscriptionsv2/tokens/#{token}")
    data && parse(data, now)
  rescue StandardError => e
    Rails.logger.warn("play billing failed: #{e.class}")
    nil
  end

  # 受け取りの確認。3日以内に返さないと、Google が自動で払い戻す
  def acknowledge(subscription, token)
    uri = URI("#{API}/#{package}/purchases/subscriptions/#{subscription.product_id}/tokens/#{token}:acknowledge")
    request = Net::HTTP::Post.new(uri, "authorization" => "Bearer #{access_token}", "content-type" => "application/json")
    request.body = "{}"
    send_request(uri, request).is_a?(Net::HTTPSuccess)
  rescue StandardError => e
    Rails.logger.warn("play acknowledge failed: #{e.class}")
    false
  end

  private

  def parse(data, now)
    return nil unless VALID_STATES.include?(data["subscriptionState"])

    item = Array(data["lineItems"]).find { |line| PremiumPlan.key_for(line["productId"]) }
    expires_at = item && Time.zone.parse(item["expiryTime"].to_s)
    return nil unless expires_at && expires_at > now

    Subscription.new(plan: PremiumPlan.key_for(item["productId"]), product_id: item["productId"], expires_at: expires_at,
                     needs_acknowledgement: data["acknowledgementState"] == "ACKNOWLEDGEMENT_STATE_PENDING")
  end

  def package = ENV["GOOGLE_PLAY_PACKAGE_NAME"]

  def get(url)
    uri = URI(url)
    response = send_request(uri, Net::HTTP::Get.new(uri, "authorization" => "Bearer #{access_token}"))
    JSON.parse(response.body) if response.is_a?(Net::HTTPSuccess)
  end

  def send_request(uri, request)
    Net::HTTP.start(uri.host, uri.port, use_ssl: true, open_timeout: TIMEOUT_SECONDS, read_timeout: TIMEOUT_SECONDS) { |http| http.request(request) }
  end

  # サービスアカウントの鍵で署名した JWT を、短い期限のアクセストークンに交換する
  def access_token
    @access_token ||= begin
      request = Net::HTTP::Post.new(TOKEN_URI)
      request.set_form_data(grant_type: "urn:ietf:params:oauth:grant-type:jwt-bearer", assertion: signed_jwt)
      JSON.parse(send_request(TOKEN_URI, request).body).fetch("access_token")
    end
  end

  def signed_jwt(now = Time.current)
    account = JSON.parse(ENV["GOOGLE_PLAY_SERVICE_ACCOUNT_JSON"])
    claims = { iss: account.fetch("client_email"), scope: SCOPE, aud: TOKEN_URI.to_s, iat: now.to_i, exp: (now + JWT_LIFETIME).to_i }
    body = [ { alg: "RS256", typ: "JWT" }, claims ].map { |part| Base64.urlsafe_encode64(part.to_json, padding: false) }.join(".")
    signature = OpenSSL::PKey::RSA.new(account.fetch("private_key")).sign("SHA256", body)
    "#{body}.#{Base64.urlsafe_encode64(signature, padding: false)}"
  end
end
