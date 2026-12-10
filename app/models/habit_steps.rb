# 習慣の「段階（ステップ）」のルール。おすすめから作った習慣は、ごく小さな一歩から少しずつ進む。
# どの段階にいるか（step / step_started_on）は CustomRoutine が保存し、進み方のルールはここにまとめる。
class HabitSteps
  # 段階を上げる提案を出すまでの「できた」回数（この段階で、これだけできたら次の一歩を勧める）
  UP_AFTER_CHECKS = 5
  DIRECTIONS = { "next" => 1, "back" => -1 }.freeze

  def initialize(routine)
    @routine = routine
  end

  # 自分で名前をつけた習慣には、段階がない
  def available? = @routine.preset_key.present?

  # 段階ごとの「やること」（locale: custom_routines.preset_steps.<key>）
  def texts = available? ? I18n.t("custom_routines.preset_steps.#{@routine.preset_key}") : []
  def max = texts.size
  def current = @routine.step
  def current_text = texts[current - 1]
  def can_go_back? = available? && current > 1

  # この段階を始めてから「できた」を何回押したか
  def checks_count = @routine.checks.where(checked_on: (@routine.step_started_on || @routine.created_at.to_date)..).count

  # 十分できたので、次の一歩を勧める（上げるかどうかは本人が決める。勝手には上がらない）
  def ready_for_next? = available? && current < max && checks_count >= UP_AFTER_CHECKS

  # 段階を1つ上げる("next") / 戻す("back")。知らない向きや範囲外なら何もしない。戻しても責めない（記録は消えない）
  # from はボタンを表示したときの段階。いまと違えば、そのボタンはもう反映済みなので何もしない（二重に送られても1段階）
  def move!(direction, from: nil, today: Date.current)
    offset = DIRECTIONS[direction.to_s]
    return unless offset && available?

    @routine.with_lock do
      next if from.present? && from.to_i != current
      next unless (current + offset).between?(1, max)

      @routine.update!(step: current + offset, step_started_on: today)
    end
  end
end
