# プロフィールの個人統計: 期間の合計分数・活動日数、連続記録、今月のポイント、カレンダー用の活動日。
# 「活動日」は、基本のルーティンか自分のルーティンを1つでもできた日。既にある記録から毎回計算する。
class PersonalStats
  PERIODS = [ 7, 30, 90 ].freeze
  DEFAULT_PERIOD = 30
  MAX_POINTS = 100
  POINTS_PER_ACHIEVEMENT = 2 # 今月の達成1回ごとのポイント

  attr_reader :period

  def initialize(user, period: DEFAULT_PERIOD, today: Date.current)
    @user = user
    @today = today
    @period = PERIODS.include?(period.to_i) ? period.to_i : DEFAULT_PERIOD
  end

  def total_minutes
    range = (@today - (period - 1)).beginning_of_day..@today.end_of_day
    @user.activity_logs.where(completed_at: range).sum(:actual_seconds) / 60
  end

  def active_days = active_dates.count { |date| date > @today - period }

  # 今日まで続いている日数。今日がまだでも、昨日まで続いていれば途切れていない扱い
  def current_streak
    day = active_dates.include?(@today) ? @today : @today - 1
    count = 0
    while active_dates.include?(day)
      count += 1
      day -= 1
    end
    count
  end

  def longest_streak
    active_dates.to_a.sort.slice_when { |before, after| after - before > 1 }.map(&:size).max || 0
  end

  def points
    month = @today.beginning_of_month..@today
    achievements = @user.routine_logs.where(achieved: true, recorded_on: month).count + custom_checks.where(checked_on: month).count
    [ achievements * POINTS_PER_ACHIEVEMENT, MAX_POINTS ].min
  end

  def active_on?(date) = active_dates.include?(date)

  private

  def custom_checks = CustomRoutineCheck.joins(:custom_routine).where(custom_routines: { user_id: @user.id })

  def active_dates
    @active_dates ||= (@user.routine_logs.where(achieved: true, recorded_on: ..@today).pluck(:recorded_on) +
                       custom_checks.where(checked_on: ..@today).pluck(:checked_on)).to_set
  end
end
