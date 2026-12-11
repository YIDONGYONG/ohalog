# 習慣の「段階（ステップ）」のルール。おすすめから作った習慣は、ごく小さな一歩から少しずつ進む。
# SMART の目標から作った習慣は、本人の8段階(RoutineLevel)を使う。
# どの段階にいるか（step / step_started_on）は CustomRoutine が保存し、進み方のルールはここにまとめる。
class HabitSteps
  # 直近の「やる日」7回を見て、次へ進むか、軽くするかを勧める（どちらも本人が決める）
  WINDOW_DAYS = 7
  UP_AFTER_CHECKS = 5       # 7回のうち5回、全部できたら次の一歩を勧める
  EASIER_AT_MOST_CHECKS = 2 # 7回のうち2回以下なら、一段階軽くすることを勧める
  DIRECTIONS = { "next" => 1, "back" => -1 }.freeze

  def initialize(routine)
    @routine = routine
  end

  # 自分で名前をつけただけの習慣には、段階がない
  def available? = own_levels? || @routine.preset_key.present?
  def own_levels? = @routine.levels.to_a.any?

  # 段階ごとの「やること」。本人の8段階があればそれ、なければおすすめの文言（locale: custom_routines.preset_steps.<key>）
  def texts
    return @routine.levels.to_a.map(&:action_title) if own_levels?

    @routine.preset_key.present? ? I18n.t("custom_routines.preset_steps.#{@routine.preset_key}") : []
  end
  def max = texts.size
  def current = @routine.step
  def current_text = texts[current - 1]
  def can_go_back? = available? && current > 1

  # この段階を始めてから、直近の7回のうち全部できた回数（「最小だけ」の日は続けた記録にはなるが、次へ進む回数には数えない）。
  # 段階を上げた日の記録は前の段階のものなので、目標設定の習慣では段階の番号でも絞る
  def checks_count(today = Date.current)
    done = @routine.checks.where(kind: "full", checked_on: [ started_on, window_start(today) ].max..)
    done = done.where(level_number: current) if @routine.goal_preset?
    done.count
  end

  # まだ上の段階があるか / 次を勧めるまで、あと何回か
  def more_steps? = available? && current < max
  def remaining_for_next = [ UP_AFTER_CHECKS - checks_count, 0 ].max

  # 十分できたので、次の一歩を勧める（上げるかどうかは本人が決める。勝手には上がらない）
  def ready_for_next? = more_steps? && remaining_for_next.zero?

  # いまの段階がむずかしそうか。この段階で7回分の日がたってから判断し、今日はまだこれからなので数えない。
  # 「最小だけ」の日も、できた日に数える
  def struggling?(today = Date.current)
    return false unless can_go_back? && !@routine.checked_on?(today)

    yesterday = today - 1
    from = window_start(yesterday)
    started_on <= from && @routine.checks.where(checked_on: from..yesterday).count <= EASIER_AT_MOST_CHECKS
  end

  # 段階を1つ上げる("next") / 戻す("back")。知らない向きや範囲外なら何もしない。戻しても責めない（記録は消えない）
  # from はボタンを表示したときの段階。いまと違えば、そのボタンはもう反映済みなので何もしない（二重に送られても1段階）
  def move!(direction, from: nil, today: Date.current)
    offset = DIRECTIONS[direction.to_s]
    return unless offset && available?

    @routine.with_lock do
      next if from.present? && from.to_i != current
      next unless (current + offset).between?(1, max)

      previous = current
      @routine.update!(step: previous + offset, step_started_on: today)
      @routine.level_changes.create!(from_level: previous, to_level: previous + offset, changed_on: today)
    end
  end

  private

  def started_on = @routine.step_started_on || @routine.created_at.to_date

  # last からさかのぼって7回目の「やる日」。休みの曜日は数えない（曜日がひとつもなければ、ただの7日前まで）
  def window_start(last)
    return last - (WINDOW_DAYS - 1) if @routine.weekdays.empty?

    (0..).lazy.map { |back| last - back }.select { |date| @routine.active_on?(date) }.first(WINDOW_DAYS).last
  end
end
