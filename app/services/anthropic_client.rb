require "net/http"

# Claude API（Messages）への最小の呼び出し口。gem は使わず標準の Net::HTTP だけで送る。
# 鍵（ANTHROPIC_API_KEY）は環境変数で渡す。未設定・失敗のときは nil を返し、呼び出し側が定型文に切り替える。
class AnthropicClient
  ENDPOINT = URI("https://api.anthropic.com/v1/messages")
  API_VERSION = "2023-06-01"
  DEFAULT_MODEL = "claude-haiku-5-5" # 短い一言なので、安くて速いモデルで十分
  MAX_TOKENS = 200
  TIMEOUT_SECONDS = 8

  def configured? = ENV["ANTHROPIC_API_KEY"].present?
  def model = ENV["COACH_MODEL"].presence || DEFAULT_MODEL

  # 返ってきた文章（失敗したら nil）
  def complete(system:, user:)
    return nil unless configured?

    response = post(system, user)
    return nil unless response.is_a?(Net::HTTPSuccess)

    JSON.parse(response.body).dig("content", 0, "text")
  rescue StandardError => e
    Rails.logger.warn("anthropic failed: #{e.class}")
    nil
  end

  private

  def post(system, user)
    request = Net::HTTP::Post.new(ENDPOINT, "content-type" => "application/json", "x-api-key" => ENV["ANTHROPIC_API_KEY"],
                                            "anthropic-version" => API_VERSION)
    request.body = { model: model, max_tokens: MAX_TOKENS, system: system, messages: [ { role: "user", content: user } ] }.to_json
    Net::HTTP.start(ENDPOINT.host, ENDPOINT.port, use_ssl: true, open_timeout: TIMEOUT_SECONDS, read_timeout: TIMEOUT_SECONDS) { |http| http.request(request) }
  end
end
