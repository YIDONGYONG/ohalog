# SNS に載せる「できた！」カードの中身。続けて2日以上なら連続の日数、そうでなければ通算の日数を大きく出す。
# 名前や習慣の内容はカードに入れない（公開しても個人のことが分からないように）。
class ShareCard
  STREAK_FROM = 2
  # この日数ちょうど続いた日に、プレミアムをそっと案内する（毎日は出さない）
  PREMIUM_PROMPT_STREAK = 7

  def initialize(stats:, total_days:, today: Date.current)
    @stats = stats
    @total_days = total_days
    @today = today
  end

  # 今日ひとつでもできた日にだけ出す
  def available? = @stats.active_on?(@today)

  def week_streak? = available? && @stats.current_streak == PREMIUM_PROMPT_STREAK

  def streak? = @stats.current_streak >= STREAK_FROM
  def number = streak? ? @stats.current_streak : @total_days
  def kind = streak? ? "streak" : "total"
end
