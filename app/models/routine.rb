class Routine < ApplicationRecord
  # 最大レベル
  MAX_LEVEL = 8
  # 開発・検証用: 環境変数 DEBUG_TIMER_SECONDS=10 のように指定すると、全タイマーをその秒数にできる(本番では無視)
  DEBUG_TIMER_SECONDS = (ENV["DEBUG_TIMER_SECONDS"].to_i if ENV["DEBUG_TIMER_SECONDS"].present? && !Rails.env.production?)

  # レベルの上げ下げはここでは行わない（週ごとの判定: WeeklyEvaluator と User#change_level!）

  belongs_to :user
  has_many :logs, class_name: "RoutineLog", dependent: :destroy

  # カテゴリ（運動・瞑想・読書・1日の計画）

  enum :category, { exercise: 0, meditation: 1, reading: 2, planning: 3 }

  # 同じユーザーが同じカテゴリを重複して持てない
  validates :category, presence: true, uniqueness: { scope: :user_id }
  validates :current_level, inclusion: { in: 1..MAX_LEVEL }

  # 活動の定義。kind は :timer(時間を測る) / :count(回数・分量) / :check(行動の確認)
  #   label は表示文のもと。%{value} があれば値(10秒・1ページ など)をその位置に入れる(ActivityText 参照)
  def self.timer_goal(label, seconds, note: nil) = { label: label, kind: :timer, seconds: seconds, note: note }.compact
  def self.count_goal(label, amount, unit) = { label: label, kind: :count, amount: amount, unit: unit }
  def self.check_goal(label, amount: nil, unit: nil) = { label: label, kind: :check, amount: amount, unit: unit }.compact
  private_class_method :timer_goal, :count_goal, :check_goal

  # 各レベルの目標 (index 0 = レベル1)
  LEVELS = [
    { concept: "スモールスタート（ハードルをゼロに）",
      exercise: timer_goal("玄関の前に%{value}立つ", 10), meditation: count_goal("深呼吸", 1, "回"),
      reading: count_goal("本を %{value}読む", 1, "ページ"), planning: check_goal("今日やることを %{value}書き出す", amount: 1, unit: "つ") },
    { concept: "行動開始（体を軽く起こす）",
      exercise: timer_goal("軽い足踏み", 60), meditation: timer_goal("瞑想", 120),
      reading: timer_goal("読書", 180), planning: check_goal("メモ帳で今日の予定を確認する") },
    { concept: "習慣の固定（実行の定着）",
      exercise: timer_goal("ストレッチ", 180), meditation: timer_goal("瞑想", 300),
      reading: timer_goal("読書", 300), planning: check_goal("今日やることを %{value}書き出す", amount: 2, unit: "つ") },
    { concept: "時間拡張（初級フェーズ）",
      exercise: timer_goal("ジョギング", 300), meditation: timer_goal("瞑想", 480),
      reading: timer_goal("読書", 480), planning: check_goal("簡単な優先順位をつける") },
    { concept: "リズム形成（中級フェーズ）",
      exercise: timer_goal("ジョギング", 480), meditation: timer_goal("瞑想", 600),
      reading: timer_goal("読書", 600), planning: check_goal("主要なスケジュールの時間設定") },
    { concept: "没入誘導（上級フェーズ）",
      exercise: timer_goal("ジョギング", 600), meditation: timer_goal("瞑想", 780),
      reading: timer_goal("読書", 780), planning: check_goal("一日のスケジュールの枠組みを作る") },
    { concept: "最終整備（完成へのステップ）",
      exercise: timer_goal("ジョギング", 720), meditation: timer_goal("瞑想", 960),
      reading: timer_goal("読書", 960), planning: check_goal("詳細なタイムスケジュール配分") },
    { concept: "完成期（朝の1時間を支配完了）",
      exercise: timer_goal("ジョギング", 900, note: "日光浴"), meditation: timer_goal("瞑想", 1200, note: "最高の状態"),
      reading: timer_goal("読書", 1200, note: "深い没入"), planning: timer_goal("一日のスケジュール完成 (%{value})", 300) }
  ].freeze

  # カテゴリごとの一言説明（カード小見出し）
  CATEGORY_TAGLINES = { "exercise" => "からだを動かす", "meditation" => "心を整える", "reading" => "知識を広げる", "planning" => "一日を設計する" }.freeze

  # カテゴリの日本語表示名
  CATEGORY_LABELS = { "exercise" => "運動", "meditation" => "瞑想", "reading" => "読書", "planning" => "1日の計画" }.freeze

  # 表示用ヘルパー: 名前・説明・現在レベルの目標・コンセプト・最大/記録済み判定
  def category_label = CATEGORY_LABELS[category]
  def category_tagline = CATEGORY_TAGLINES[category]
  def level_data(level = current_level) = LEVELS[level - 1]
  def activity(level = current_level) = level_data(level)[category.to_sym]
  def goal(level = current_level) = ActivityText.text(activity(level))
  # タイマーの実際の長さ(秒)。サーバーの検証(ActivityLog)と画面の両方がこの値を使う
  def timer_seconds = DEBUG_TIMER_SECONDS || activity[:seconds]
  def recorded_today? = last_recorded_on == Date.current

  # 今日の達成を記録する。fully=false は「途中でやめた」(できた分は認めるが、週のクリア日には数えない)。:recorded / nil(記録済み)
  def record_achieved!(fully: true)
    record_today!(achieved: true, fully: fully)
  end

  # 「今日は休む」を記録する。レベルは下がらない。:recorded / nil(記録済み)
  def record_missed!
    record_today!(achieved: false, fully: false)
  end

  # 「最小だけ」で記録した今日を、全部できたに直す
  def upgrade_today!
    logs.where(recorded_on: Date.current, achieved: true).update_all(completed_fully: true, updated_at: Time.current)
  end

  # 今日の記録を取り消して、まだの状態に戻す
  def undo_today!
    with_lock do
      next unless recorded_today?

      logs.where(recorded_on: Date.current).destroy_all
      ActivityLog.where(user: user, activity_key: category).completed_on(Date.current).destroy_all
      update!(last_recorded_on: logs.maximum(:recorded_on))
    end
  end

  private

  # 行をロックして確認から保存までを直列にする（同時リクエストで二重記録・500にならないように）
  def record_today!(achieved:, fully:)
    with_lock do
      next if recorded_today?

      update!(last_recorded_on: Date.current)
      write_log!(achieved, fully: fully)
      :recorded
    end
  end

  # 今日の記録を1件だけ保存する（同じ日に再記録されても重複させない）
  def write_log!(achieved, fully:)
    logs.find_or_initialize_by(recorded_on: Date.current).update!(achieved: achieved, completed_fully: fully)
  end
end
