# ユーザーが自分で作る習慣。基本の4つ（Routine）と違い、レベルの段階や週ごとの判定はなく、「できた」をチェックするだけ。
# 基本の4つの「全部できた日」や、レベルアップの条件には数えない（既存のルールを変えないため）。
class CustomRoutine < ApplicationRecord
  # 無料で作れる数と、プレミアムで作れる数
  MAX_PER_USER = 3
  PREMIUM_MAX_PER_USER = 30
  NAME_MAX = 20
  MINUTES_RANGE = 1..60
  # 選べるアイコン（形は views/custom_routines/_icon で描く）
  ICONS = %w[leaf water heart pen walk star meal glass bed diary no_phone pill no_food no_alcohol cleaner sun no_smoking money_bag].freeze
  # やる曜日。Date#wday と同じ（0=日曜 … 6=土曜）。既定は毎日
  WEEKDAYS = (0..6).to_a.freeze
  # 時間帯の目安（表示だけで、時刻の判定には使わない）
  TIMES_OF_DAY = %w[anytime morning afternoon evening].freeze

  # おすすめの習慣（作成画面でワンタップで入力できる）。名前は locale の custom_routines.presets.<key>
  # 朝に人気の習慣を、アイコン・時間帯と一緒に持つ。やる内容と時間は、段階ごとの文言（locale: custom_routines.preset_steps.<key>）で決まる
  PRESETS = {
    "water"     => { icon: "water", time_of_day: "morning" },
    "window"    => { icon: "leaf",  time_of_day: "morning" },
    "breakfast" => { icon: "heart", time_of_day: "morning" },
    "stretch"   => { icon: "walk",  time_of_day: "morning" },
    "walk"      => { icon: "walk",  time_of_day: "morning" },
    "sunlight"  => { icon: "star",  time_of_day: "morning" },
    "gratitude" => { icon: "heart", time_of_day: "morning" },
    "journal"   => { icon: "pen",   time_of_day: "evening" }
  }.freeze

  # 目標設定で選ぶ人気の習慣（並び順 = 画面の順）。minutes は段階ごとのタイマーの分数（nil はタイマーなし）。
  # 段階の文言は locale の custom_routines.preset_steps.<key> で、数は minutes とそろえる。
  # どの習慣も同じ6段階: 1 ごく小さく / 2 いつやるかを決める / 3 くり返す / 4 少し増やす / 5 忙しい日の備え / 6 目標の量を続ける
  GOAL_PRESETS = {
    "muscle_goal"  => { icon: "walk",  minutes: [ nil, 5, 10, 20, 20, 30 ] },
    "stretch_goal" => { icon: "leaf",  minutes: [ nil, 3, 5, 10, 10, 15 ] },
    "reading_goal" => { icon: "pen",   minutes: [ nil, 3, 5, 10, 10, 20 ] },
    "water_goal"   => { icon: "water", minutes: [ nil, nil, nil, nil, nil, nil ] }
  }.freeze
  # 「自分で決めて作る」の上に並べる人気の習慣21個（並び順 = 順位）。どれも6段階で、形は GOAL_PRESETS と同じ
  LIBRARY_PRESETS = {
    "lib_sleep" => { icon: "bed", minutes: [ nil, nil, nil, nil, nil, nil ] },
    "lib_early_bed" => { icon: "star", minutes: [ nil, nil, nil, nil, nil, nil ] },
    "lib_wake" => { icon: "sun", minutes: [ nil, nil, nil, nil, nil, nil ] },
    "lib_no_phone" => { icon: "no_phone", minutes: [ nil, nil, nil, nil, nil, nil ] },
    "lib_routine" => { icon: "star", minutes: [ nil, nil, nil, nil, nil, nil ] },
    "lib_meal" => { icon: "meal", minutes: [ nil, nil, nil, nil, nil, nil ] },
    "lib_water" => { icon: "glass", minutes: [ nil, nil, nil, nil, nil, nil ] },
    "lib_snack" => { icon: "leaf", minutes: [ nil, nil, nil, nil, nil, nil ] },
    "lib_sugar" => { icon: "no_food", minutes: [ nil, nil, nil, nil, nil, nil ] },
    "lib_medicine" => { icon: "pill", minutes: [ nil, nil, nil, nil, nil, nil ] },
    "lib_alcohol" => { icon: "no_alcohol", minutes: [ nil, nil, nil, nil, nil, nil ] },
    "lib_smoking" => { icon: "no_smoking", minutes: [ nil, nil, nil, nil, nil, nil ] },
    "lib_screen" => { icon: "leaf", minutes: [ nil, nil, nil, nil, nil, nil ] },
    "lib_delivery" => { icon: "heart", minutes: [ nil, nil, nil, nil, nil, nil ] },
    "lib_money" => { icon: "pen", minutes: [ nil, nil, nil, nil, nil, nil ] },
    "lib_saving" => { icon: "money_bag", minutes: [ nil, nil, nil, nil, nil, nil ] },
    "lib_diary" => { icon: "diary", minutes: [ nil, nil, nil, nil, nil, 5 ] },
    "lib_gratitude" => { icon: "heart", minutes: [ nil, nil, nil, nil, nil, nil ] },
    "lib_mood" => { icon: "heart", minutes: [ nil, nil, nil, nil, nil, nil ] },
    "lib_study" => { icon: "pen", minutes: [ nil, 5, 10, 20, 20, 30 ] },
    "lib_cleaning" => { icon: "cleaner", minutes: [ nil, nil, nil, 5, 5, 15 ] }
  }.freeze
  # 新しい習慣の画面で最初に見せる6つ。選びやすいように、分野（睡眠・水・食事・勉強・日記・掃除）を散らす。残りは「＋」の画面の一覧から選ぶ
  FEATURED_LIBRARY_KEYS = %w[lib_sleep lib_water lib_meal lib_study lib_diary lib_cleaning].freeze
  # 段階を選んで始められる習慣すべて
  STAGED_PRESETS = GOAL_PRESETS.merge(LIBRARY_PRESETS).freeze
  # アラームは1日1回。水の習慣だけは、最初の時刻から1時間ごとに、杯数の回数だけ鳴る。
  # はじめに入れておく時刻（時, 分）は、その習慣をやりそうな時間。ここにない習慣は9時
  DEFAULT_FIRST_ALARM = 9 * 60
  DEFAULT_ALARMS = {
    "muscle_goal" => [ 19, 0 ], "stretch_goal" => [ 7, 0 ], "reading_goal" => [ 22, 0 ],
    "lib_sleep" => [ 22, 0 ], "lib_early_bed" => [ 21, 30 ], "lib_wake" => [ 7, 0 ], "lib_no_phone" => [ 22, 0 ],
    "lib_routine" => [ 7, 0 ], "lib_meal" => [ 12, 0 ], "lib_snack" => [ 20, 0 ], "lib_sugar" => [ 12, 0 ],
    "lib_medicine" => [ 8, 0 ], "lib_alcohol" => [ 18, 0 ], "lib_smoking" => [ 8, 0 ], "lib_screen" => [ 19, 0 ],
    "lib_delivery" => [ 17, 0 ], "lib_money" => [ 21, 0 ], "lib_saving" => [ 12, 0 ], "lib_diary" => [ 22, 0 ],
    "lib_gratitude" => [ 22, 0 ], "lib_mood" => [ 21, 0 ], "lib_study" => [ 20, 0 ], "lib_cleaning" => [ 10, 0 ]
  }.transform_values { |hour, minute| hour * 60 + minute }.freeze
  ALARM_INTERVAL_MINUTES = 60
  MINUTES_PER_DAY = 24 * 60

  belongs_to :user
  has_many :checks, class_name: "CustomRoutineCheck", dependent: :destroy
  has_one :habit_plan, dependent: :destroy
  has_many :levels, -> { order(:level_number) }, class_name: "RoutineLevel", dependent: :delete_all
  has_many :level_changes, dependent: :delete_all

  validates :name, presence: true, length: { maximum: NAME_MAX }
  validates :icon, inclusion: { in: ICONS }
  validates :minutes, numericality: { only_integer: true, in: MINUTES_RANGE }, allow_nil: true
  validates :time_of_day, inclusion: { in: TIMES_OF_DAY }
  validates :preset_key, inclusion: { in: PRESETS.keys + STAGED_PRESETS.keys }, allow_nil: true
  validate :deadline_not_past, if: :deadline_on_changed?
  validates :cue, inclusion: { in: ->(_) { TinyGoal::CUES.keys } }, allow_nil: true
  validate :step_within_range
  validates :weekdays, presence: true
  validate :weekdays_in_range
  validate :within_limit, on: :create
  before_validation :normalize_weekdays
  before_create :start_first_step

  # 並び順（小さい順）。同じ並び順なら作った順
  scope :in_order, -> { order(:position, :created_at, :id) }

  def checked_on?(date = Date.current) = checks.exists?(checked_on: date)

  # 1つ上(:up)または下(:down)へ動かす。いまの並びを 0,1,2… と振り直してから入れ替えるので、並び順が重複していても安全
  def move!(direction)
    list = user.custom_routines.in_order.to_a
    from = list.index(self)
    to = direction.to_s == "up" ? from - 1 : from + 1
    return if to.negative? || to >= list.size

    list[from], list[to] = list[to], list[from]
    transaction { list.each_with_index { |routine, index| routine.update_columns(position: index) } }
  end

  # 今日やること。段階がある習慣は、いまの段階の内容
  def todays_text = steps.available? ? steps.current_text : name

  # 目標設定の画面で選んだ習慣か
  def goal_preset? = STAGED_PRESETS.key?(preset_key)

  # 忙しい日に「これだけでいい」行動（locale: custom_routines.preset_backup.<key>）。おすすめの習慣でなければ nil
  def backup_action = (I18n.t("custom_routines.preset_backup.#{preset_key}") if goal_preset?)

  # いまの段階をタイマーで行うときの秒数。タイマーがない段階は nil
  def timer_seconds
    minutes = STAGED_PRESETS.dig(preset_key, :minutes, step - 1)
    Routine::DEBUG_TIMER_SECONDS || minutes * 60 if minutes
  end

  # ブラウザに残すタイマーの状態の名前（基本の4つのカテゴリ名と重ならないようにする）
  def timer_key = "custom-#{id}"

  # 水の習慣の杯数は WaterCups が担当する（cups は今日の杯数のカラム）
  def cups_tracker = WaterCups.new(self)

  # フォームの ON/OFF と最初の時刻（"09:00"）からアラームを設定する。OFF や読めない時刻なら空
  def assign_alarm(on, first_time)
    match = on.present? && first_time.to_s.match(/\A([01]\d|2[0-3]):([0-5]\d)\z/)
    self.alarm_times = match ? [ match[1].to_i * 60 + match[2].to_i ] : []
  end

  # アラームの欄にはじめに入れておく時刻
  def default_alarm = DEFAULT_ALARMS.fetch(preset_key, DEFAULT_FIRST_ALARM)

  # 実際に鳴る時刻。水の習慣はいまの段階の杯数の回数だけ1時間ごと（日付をまたぐ分は鳴らさない）。ほかは1回
  def alarm_schedule
    first = alarm_times.first
    return [] unless first
    return [ first ] unless cups_tracker.available?

    Array.new(cups_tracker.target) { |index| first + index * ALARM_INTERVAL_MINUTES }.select { |minutes| minutes < MINUTES_PER_DAY }
  end

  # 段階（ステップ）の進み方は HabitSteps が担当する
  def steps = HabitSteps.new(self)

  # この日にやる習慣か（やらない曜日は「今日はお休み」として見せる）
  def active_on?(date = Date.current) = weekdays.include?(date.wday)

  # 毎日やる習慣か（表示で曜日を省くため）
  def every_day? = weekdays.sort == WEEKDAYS

  # 今日のチェック。すでにあれば増やさない（二重に押しても1日1件）。
  # 最小の記録のあとに全部できたら full に書き換える。逆には下げない
  def check!(date = Date.current, kind: "full")
    record = checks.find_or_create_by!(checked_on: date) do |check|
      check.kind = kind
      check.level_number = step if steps.available?
    end
    record.update!(kind: "full") if kind == "full" && record.minimum?
    record
  rescue ActiveRecord::RecordNotUnique
    checks.find_by(checked_on: date)
  end

  # 今週（月曜から）の記録の数を、full / minimum に分けて返す
  def week_counts(today = Date.current)
    counts = checks.where(checked_on: today.beginning_of_week..today).group(:kind).count
    CustomRoutineCheck::KINDS.index_with { |kind| counts.fetch(kind, 0) }
  end

  def uncheck!(date = Date.current)
    checks.where(checked_on: date).destroy_all
    update_columns(cups: 0) if cups_on == date
  end

  private

  # 作ったその日から、最初の段階を数え始める
  def start_first_step
    self.step_started_on ||= Date.current
  end

  def deadline_not_past
    errors.add(:deadline_on, :past) if deadline_on && deadline_on < Date.current
  end

  def step_within_range
    return unless steps.available? && !step.between?(1, [ steps.max, 1 ].max)

    errors.add(:step, :inclusion)
  end

  # フォームからは文字列で届くので、整数に直して重複を除き、並べておく（空欄は取り除く）
  def normalize_weekdays
    self.weekdays = Array(weekdays).reject(&:blank?).map(&:to_i).uniq.sort
  end

  def weekdays_in_range
    errors.add(:weekdays, :inclusion) unless (weekdays - WEEKDAYS).empty?
  end

  def within_limit
    return unless user

    # 同時に作成しても上限を超えないよう、保存が終わるまでユーザーの行をロックして数える
    User.lock.where(id: user.id).pick(:id)
    return unless user.custom_routines_full?

    errors.add(:base, :limit_reached, count: user.custom_routine_limit)
  end
end
