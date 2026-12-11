# 朝の「今日のひとこと」。その人の最近の様子に合わせて、AI（なければ定型文）が一言そえる。
#
# 外部（Claude API）に送るのは、名前もメールも目標の文章も含まない「数字だけの状況」。
# 自由な文章を送らないので、入力の悪用（プロンプトインジェクション）の余地もない。
# 1人1日1回（言語ごと）だけ作って保存し、ゲストには AI を使わせない（費用の保護）。
class MorningCoach
  # 全ユーザー合計の、1日あたりのAI呼び出しの上限（想定外の費用を防ぐ）
  DAILY_AI_LIMIT = 300
  MAX_CHARS = 100
  RECENT_DAYS = 7
  RETURNING_AFTER_DAYS = 3 # この日数、記録がなければ「おかえり」の状況
  STEADY_CLEAR_DAYS = 5 # 直近7日にこれだけ達成していたら「安定」の状況

  SYSTEM_PROMPT = <<~TEXT.freeze
    あなたは、朝の習慣づくりアプリ「コツログ」のやさしいコーチです。
    利用者の最近の状況（数字）を受けて、今日の朝に向けた一言を%<language>sで書いてください。
    守ること:
    - 1〜2文、%<max>d文字以内。絵文字は使わない。
    - 「休んでも責めない」が最優先。できなかったことを指摘したり、叱ったり、焦らせたりしない。
    - 命令ではなく、そっと背中を押す言い方にする。ごく小さな一歩を勧める。
    - 与えられていない数字や事実を作らない。
    - 一言の本文だけを返す（前置き・引用符・見出しは不要）。
  TEXT

  def initialize(client: AnthropicClient.new, today: Date.current)
    @client = client
    @today = today
  end

  # 今日のメッセージ（保存済みならそれを、なければ作って保存して返す）
  def message_for(user)
    saved(user) || create_for(user)
  end

  private

  def saved(user) = CoachMessage.find_by(user: user, for_date: @today, locale: I18n.locale.to_s)

  def create_for(user)
    situation = situation_for(user)
    text = ai_text(user, situation)
    CoachMessage.create!(user: user, for_date: @today, locale: I18n.locale.to_s, body: text || fallback_text(situation), source: text ? "ai" : "fallback")
  rescue ActiveRecord::RecordNotUnique
    saved(user) || raise # 同時に2回開かれても、1件にそろえる
  end

  def ai_text(user, situation)
    return nil if user.guest? || !@client.configured? || ai_limit_reached?

    system = format(SYSTEM_PROMPT, max: max_chars, language: AiStepGenerator::LANGUAGES.fetch(I18n.locale, "日本語"))
    raw = @client.complete(system: system, user: stats_for(user, situation).to_json)
    clean(raw)
  end

  # 英語は、同じ内容でも文字数が多くなる
  def max_chars = I18n.locale == :en ? MAX_CHARS * 2 : MAX_CHARS

  def ai_limit_reached? = CoachMessage.where(for_date: @today, source: "ai").count >= DAILY_AI_LIMIT

  # 前後の空白・引用符を取り除き、長すぎるときは使わない（途中で切ると不自然になるため）
  def clean(raw)
    text = raw.to_s.strip.delete_prefix("「").delete_suffix("」").strip
    text.presence if text.length.between?(1, max_chars * 2)
  end

  # AIに渡す、数字だけの状況
  def stats_for(user, situation)
    { situation: situation, level: user.level, max_level: Routine::MAX_LEVEL, mornings_total: user.mornings_count,
      achieved_days_last_7: recent_days(user, achieved: true), rest_days_last_7: recent_days(user, achieved: false) }
  end

  def recent_days(user, achieved:)
    user.routine_logs.where(recorded_on: (@today - RECENT_DAYS)...@today, achieved: achieved).distinct.count(:recorded_on)
  end

  # 状況の分類: :new（まだ始めたて）/ :returning（しばらくぶり）/ :steady（安定）/ :building（ふつう）
  def situation_for(user)
    return :new if user.mornings_count.zero?
    return :returning unless user.routine_logs.where(achieved: true, recorded_on: (@today - RETURNING_AFTER_DAYS)...@today).exists?

    recent_days(user, achieved: true) >= STEADY_CLEAR_DAYS ? :steady : :building
  end

  # AIが使えないとき: 状況ごとの定型文を、日付で順番に選ぶ（毎日同じにならないように）
  def fallback_text(situation)
    options = I18n.t("coach.fallback.#{situation}")
    options[@today.yday % options.size]
  end
end
