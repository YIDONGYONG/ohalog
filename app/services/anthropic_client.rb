require "net/http"

# Claude API（Messages）への最小の呼び出し口。gem は使わず標準の Net::HTTP だけで送る。
# 鍵（ANTHROPIC_API_KEY）は環境変数で渡す。未設定・失敗のときは nil を返し、呼び出し側が定型文に切り替える。
class AnthropicClient
  ENDPOINT = URI("https://api.anthropic.com/v1/messages")
  API_VERSION = "2023-06-01"
  DEFAULT_MODEL = "claude-haiku-5-5" # 短い文章なので、安くて速いモデルで十分
  MAX_TOKENS = 200
  TIMEOUT_SECONDS = 8

  def configured? = ENV["ANTHROPIC_API_KEY"].present?
  def model = ENV["COACH_MODEL"].presence || DEFAULT_MODEL

  # 返ってきた文章（失敗したら nil）。schema を渡すと、その形の JSON の文字列が返る
  def complete(system:, user:, max_tokens: MAX_TOKENS, schema: nil, timeout: TIMEOUT_SECONDS)
    return nil unless configured?

    response = post(body(system, user, max_tokens, schema), timeout)
    return nil unless response.is_a?(Net::HTTPSuccess)

    text_from(JSON.parse(response.body))
  rescue StandardError => e
    Rails.logger.warn("anthropic failed: #{e.class}")
    nil
  end

  private

  def body(system, user, max_tokens, schema)
    request = { model: model, max_tokens: max_tokens, system: system, messages: [ { role: "user", content: user } ] }
    # 短い返答に考える時間は要らない。考える分で max_tokens を使い切らないように切る（切れないモデルもあるので、既定のモデルだけ）
    request[:thinking] = { type: "disabled" } if model == DEFAULT_MODEL
    request[:output_config] = { format: { type: "json_schema", schema: schema } } if schema
    request
  end

  # 返答には文章より前に「考えた内容」のブロックが入ることがあるので、文章のブロックを探す。
  # 断られた・途中で切れた返答は使わない
  def text_from(data)
    return nil if %w[refusal max_tokens].include?(data["stop_reason"])

    Array(data["content"]).find { |block| block["type"] == "text" }&.fetch("text", nil)
  end

  def post(payload, timeout)
    request = Net::HTTP::Post.new(ENDPOINT, "content-type" => "application/json", "x-api-key" => ENV["ANTHROPIC_API_KEY"],
                                            "anthropic-version" => API_VERSION)
    request.body = payload.to_json
    Net::HTTP.start(ENDPOINT.host, ENDPOINT.port, use_ssl: true, open_timeout: timeout, read_timeout: timeout) { |http| http.request(request) }
  end
end
