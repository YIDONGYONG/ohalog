# ペースの折れ線グラフ(SVG)の座標を計算する。X軸は開始日→期限、Y軸は開始値→目標値（超えた記録があれば広げる）
class PaceChart
  WIDTH = 320
  HEIGHT = 190
  PAD_LEFT = 44
  PAD_RIGHT = 12
  PAD_TOP = 14
  PAD_BOTTOM = 26

  def initialize(pace)
    @pace = pace
    values = [ pace.start_value, pace.target_value, *pace.logs.map { |log| log.value.to_f } ]
    @min, @max = values.minmax
    @max = @min + 1 if @max == @min
  end

  def x(date)
    ratio = (date - @pace.goal.start_date).to_f / @pace.total_days
    (PAD_LEFT + ratio.clamp(0.0, 1.0) * (WIDTH - PAD_LEFT - PAD_RIGHT)).round(1)
  end

  def y(value) = (HEIGHT - PAD_BOTTOM - (value.to_f - @min) / (@max - @min) * (HEIGHT - PAD_TOP - PAD_BOTTOM)).round(1)

  # 基準の直線（点線）の両端
  def pace_line
    { x1: x(@pace.goal.start_date), y1: y(@pace.start_value), x2: x(@pace.goal.deadline), y2: y(@pace.target_value) }
  end

  # 実際の記録の点。開始点(開始日, 開始値)から始める。期限後の記録は右端に置く
  def actual_points
    start = @pace.logs.any? { |log| log.recorded_at == @pace.goal.start_date } ? [] : [ [ @pace.goal.start_date, @pace.start_value ] ]
    (start + @pace.logs.map { |log| [ log.recorded_at, log.value ] }).map { |date, value| [ x(date), y(value) ] }
  end

  def polyline = actual_points.map { |point| point.join(",") }.join(" ")

  # 「今日」の縦線の位置（期間の外なら出さない）
  def today_x = (x(@pace.today) if @pace.today.between?(@pace.goal.start_date, @pace.goal.deadline))

  # Y軸の目盛り（開始値と目標値）
  def y_ticks = [ @pace.start_value, @pace.target_value ].map { |value| [ value, y(value) ] }
end
