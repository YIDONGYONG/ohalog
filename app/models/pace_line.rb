# ペースラインの計算。「開始日から期限まで、毎日同じ量ずつ進む」直線と、実際の累計を比べる。
# 目標値が開始値より小さい目標（体重を減らす等）も、向き(direction)をかけて同じように判定する。
class PaceLine
  attr_reader :goal, :today

  def initialize(goal, today: Date.current)
    @goal = goal
    @today = today
  end

  def start_value = goal.start_value.to_f
  def target_value = goal.target_value.to_f
  # 増やす目標は +1、減らす目標は -1
  def direction = target_value >= start_value ? 1 : -1

  # 全体の日数（0で割らないように最低1日）
  def total_days = [ (goal.deadline - goal.start_date).to_i, 1 ].max
  # 経過日数（開始前は0、期限後は全体の日数で頭打ち）
  def elapsed_days = (today - goal.start_date).to_i.clamp(0, total_days)

  # 今日の時点で、直線どおりならここにいるはずの値
  def expected_value = start_value + (target_value - start_value) * elapsed_days / total_days

  # 今日までの最新の累計（記録がなければ開始値）
  def current_value
    @current_value ||= (logs.reverse.find { |log| log.recorded_at <= today }&.value || goal.start_value).to_f
  end

  # 記録を日付順に
  def logs = @logs ||= goal.progress_logs.sort_by(&:recorded_at)

  # 現在値 − 目安。プラスなら数値が目安より大きい
  def difference = (current_value - expected_value).round(2)
  # 目標の向きで見て、目安より進んでいる量（マイナスなら遅れている）
  def lead = difference * direction

  def achieved? = (current_value - target_value) * direction >= 0
  def upcoming? = today < goal.start_date
  def overdue? = today > goal.deadline && !achieved?

  # :achieved(達成) / :upcoming(開始前) / :overdue(期限切れ) / :ahead(順調) / :behind(遅れ)
  def status
    return :achieved if achieved?
    return :upcoming if upcoming?
    return :overdue if overdue?

    lead >= 0 ? :ahead : :behind
  end

  # 達成率(%)。開始値より後退していたら0。100を超えた分もそのまま返す
  def progress_percent
    span = target_value - start_value
    return 0 if span.zero?

    [ ((current_value - start_value) / span * 100).round, 0 ].max
  end

  # 目標まであといくつ（達成していれば0）
  def remaining_amount = achieved? ? 0.0 : (target_value - current_value).abs

  # 残り日数。開始前は開始日から数える。期限を過ぎたら0
  def remaining_days = [ (goal.deadline - [ today, goal.start_date ].max).to_i, 0 ].max

  # 期限に間に合わせるための1日あたりの量。達成済み・期限切れは nil。期限の当日は残り全部
  def required_daily
    return nil if achieved? || overdue?

    remaining_amount / [ remaining_days, 1 ].max
  end
end
