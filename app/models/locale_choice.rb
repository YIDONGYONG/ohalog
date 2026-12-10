# 画面の言語を決める。本人が選んだ言語があればそれを、なければブラウザの設定に合わせる。
# 日本語でも英語でもないブラウザには英語を、設定がないときは日本語を出す。
class LocaleChoice
  SUPPORTED = %w[ja en].freeze

  def self.resolve(saved:, accept_language:)
    return saved if SUPPORTED.include?(saved)

    preferred = accept_language.to_s.split(",").map { |part| part.split(";").first.to_s.strip.downcase[0, 2] }.compact_blank
    return "ja" if preferred.empty?

    preferred.find { |code| SUPPORTED.include?(code) } || "en"
  end
end
