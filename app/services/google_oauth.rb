require "net/http"

# Google でログイン（OpenID Connect の認可コードフロー + PKCE）。gem は使わず標準の Net::HTTP で通信する。
# 鍵（GOOGLE_CLIENT_ID / GOOGLE_CLIENT_SECRET）は環境変数で渡す。
class GoogleOauth
  AUTHORIZE_URL = "https://accounts.google.com/o/oauth2/v2/auth"
  TOKEN_URI = URI("https://oauth2.googleapis.com/token")
  ISSUERS = [ "https://accounts.google.com", "accounts.google.com" ].freeze
  TIMEOUT_SECONDS = 8

  def initialize(client_id: ENV["GOOGLE_CLIENT_ID"], client_secret: ENV["GOOGLE_CLIENT_SECRET"], http: nil)
    @client_id = client_id
    @client_secret = client_secret
    @http = http || method(:post_form)
  end

  def configured? = @client_id.present? && @client_secret.present?

  # Google の同意画面の URL
  def authorize_url(redirect_uri:, state:, nonce:, code_verifier:)
    query = {
      client_id: @client_id, redirect_uri: redirect_uri, response_type: "code", scope: "openid email profile",
      state: state, nonce: nonce, prompt: "select_account",
      code_challenge: [ Digest::SHA256.digest(code_verifier) ].pack("m0").tr("+/", "-_").delete("="), code_challenge_method: "S256"
    }
    "#{AUTHORIZE_URL}?#{query.to_query}"
  end

  # 認可コードを、本人の情報（sub, email, 名前）に交換する。確かめられないときは nil。
  # ID トークンは Google のトークン窓口から HTTPS で直接受け取るので、署名の代わりに通信で発行元を確認し、中身（宛先・期限・nonce）を調べる
  def claims(code:, redirect_uri:, code_verifier:, nonce:, now: Time.current)
    return unless configured? && code.present?

    body = @http.call(TOKEN_URI, { code: code, client_id: @client_id, client_secret: @client_secret, redirect_uri: redirect_uri,
                                   code_verifier: code_verifier, grant_type: "authorization_code" })
    return unless body

    data = decode(JSON.parse(body).fetch("id_token"))
    data if valid?(data, nonce: nonce, now: now)
  rescue StandardError => e
    Rails.logger.warn("google oauth failed: #{e.class}")
    nil
  end

  private

  def decode(id_token)
    payload = id_token.split(".").fetch(1).tr("-_", "+/")
    JSON.parse(payload.ljust((payload.length + 3) / 4 * 4, "=").unpack1("m").force_encoding(Encoding::UTF_8))
  end

  # このアプリ宛てで、期限内で、このログイン操作のもので、確認済みのメールアドレスであること
  def valid?(data, nonce:, now:)
    ISSUERS.include?(data["iss"]) && data["aud"] == @client_id && data["exp"].to_i > now.to_i &&
      nonce.present? && data["nonce"] == nonce && data["sub"].present? && data["email"].present? && data["email_verified"].to_s == "true"
  end

  def post_form(uri, form)
    request = Net::HTTP::Post.new(uri)
    request.set_form_data(form)
    response = Net::HTTP.start(uri.host, uri.port, use_ssl: true, open_timeout: TIMEOUT_SECONDS, read_timeout: TIMEOUT_SECONDS) { |http| http.request(request) }
    response.body if response.is_a?(Net::HTTPSuccess)
  end
end
