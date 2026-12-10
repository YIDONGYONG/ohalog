# 習慣の「段階（ステップ）」のルール。おすすめから作った習慣は、ごく小さな一歩から少しずつ進む。
# SMART の目標から作った習慣は、本人の8段階(RoutineLevel)を使う。
# どの段階にいるか（step / step_started_on）は CustomRoutine が保存し、進み方のルールはここにまとめる。
class HabitSteps
  # 段階を上げる提案を出すまでの「できた」回数（この段階で、これだけできたら次の一歩を勧める）
  UP_AFTER_CHECKS = 5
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

  # この段階を始めてから、全部できた回数（「最小だけ」の日は続けた記録にはなるが、次へ進む回数には数えない）。
  # 段階を上げた日の記録は前の段階のものなので、目標設定の習慣では段階の番号でも絞る
  def checks_count
    done = @routine.checks.where(kind: "full", checked_on: (@routine.step_started_on || @routine.created_at.to_date)..)
    done = done.where(level_number: current) if @routine.goal_preset?
    done.count
  end

  # まだ上の段階があるか / 次を勧めるまで、あと何回か
  def more_steps? = available? && current < max
  def remaining_for_next = [ UP_AFTER_CHECKS - checks_count, 0 ].max

  # 十分できたので、次の一歩を勧める（上げるかどうかは本人が決める。勝手には上がらない）
  def ready_for_next? = more_steps? && remaining_for_next.zero?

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
end
