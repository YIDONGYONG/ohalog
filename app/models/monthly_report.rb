# 月間の振り返り。既にある記録（ルーティン記録・やってみた記録・週次レビュー）から計算する。
# 効果（集中力や健康の改善など）は測っていないので、数字で主張しない。「何回やったか」「どの曜日が難しかったか」だけを示す。
# 時間は引数で渡せる（テストで固定するため）。
class MonthlyReport
  # 曜日ごとの傾向は、経過日数がこれ以上ないと「たまたま」の影響が大きいので出さない
  MIN_DAYS_FOR_WEEKDAY = 14

  attr_reader :month_start

  def initialize(user, month: Date.current.beginning_of_month, today: Date.current)
    @user = user
    @month_start = month.beginning_of_month
    @today = today
  end

  def month_end = @month_start.end_of_month
  def range = @month_start..month_end
  def current_month? = @month_start == @today.beginning_of_month
  def previous_month = @month_start.prev_month
  def next_month = @month_start.next_month

  # 経過した日数（今月は今日まで、過去の月は月末まで。未来の月は 0）
  def days_elapsed
    return 0 if @month_start > @today

    ([ month_end, @today ].min - @month_start).to_i + 1
  end

  # 4つのルーティンのうち、達成を記録した延べ回数
  def total_runs = achieved_logs.count

  # 1つでも達成した日（迎えた朝）の数
  def active_days = active_dates.size

  # 4つすべてできた日の数
  def clear_days = @user.clear_days(@month_start..[ month_end, @today ].min)

  def empty? = total_runs.zero?

  # カテゴリ別の達成回数（4つとも、0回でも入れる）
  def runs_by_category
    @runs_by_category ||= begin
      counts = achieved_logs.joins(:routine).group("routines.category").count
      Routine.categories.to_h { |name, value| [ name, counts[value] || counts[name] || 0 ] }
    end
  end

  # いちばん多く続けたルーティン。同数なら先の順序（運動→瞑想→読書→計画）
  def top_category
    return if empty?

    runs_by_category.max_by { |_, count| count }.first
  end

  # 一番、達成日が少なかった曜日（0=日曜…6=土曜）。傾向が出ないとき（期間が短い・差がない）は nil
  def hardest_weekday
    return if empty? || days_elapsed < MIN_DAYS_FOR_WEEKDAY

    rates = weekday_rates
    return if rates.values.uniq.size == 1

    rates.min_by { |wday, rate| [ rate, wday ] }.first
  end

  # 前の月の同じ日数（今月は「今日まで」）と比べた、達成した日の増減。比べる記録がなければ nil
  def active_days_change
    return if days_elapsed.zero?

    previous_start = previous_month
    previous_end = [ previous_start + days_elapsed - 1, previous_start.end_of_month ].min
    previous = @user.routine_logs.where(recorded_on: previous_start..previous_end, achieved: true)
                    .distinct.count(:recorded_on)
    return if previous.zero?

    active_days - previous
  end

  # タイマーで続けた1回あたりの平均（分）。記録がなければ nil
  def average_minutes
    seconds = @user.activity_logs.where(kind: :timer, completed_at: time_range).average(:actual_seconds)
    return unless seconds

    (seconds / 60.0).round(1)
  end

  # 自分のルーティンごとの、この月にチェックした日数。[[ルーティン, 日数], ...]（基本の4つの集計には混ぜない）
  def custom_routine_days
    routines = @user.custom_routines.in_order.to_a
    counts = CustomRoutineCheck.where(custom_routine_id: routines.map(&:id), checked_on: range).group(:custom_routine_id).count
    routines.map { |routine| [ routine, counts[routine.id] || 0 ] }
  end

  # この月にレベルが上がった回数
  def level_ups
    @user.weekly_reviews.where(outcome: :promoted, week_start: range).count
  end

  # 来月へのひと言。:weekday（苦手な曜日あり）/ :restart（記録なし）/ :keep
  def next_hint
    return :restart if empty?

    hardest_weekday ? :weekday : :keep
  end

  private

  def achieved_logs
    @achieved_logs ||= @user.routine_logs.where(recorded_on: range, achieved: true)
  end

  def active_dates
    @active_dates ||= achieved_logs.distinct.pluck(:recorded_on)
  end

  def time_range
    @month_start.in_time_zone.beginning_of_day..month_end.in_time_zone.end_of_day
  end

  # 曜日ごとの「その曜日が来た日のうち、達成した日の割合」
  def weekday_rates
    elapsed = (@month_start..[ month_end, @today ].min).group_by(&:wday).transform_values(&:size)
    done = active_dates.group_by(&:wday).transform_values(&:size)
    elapsed.to_h { |wday, days| [ wday, (done[wday] || 0).fdiv(days) ] }
  end
end
