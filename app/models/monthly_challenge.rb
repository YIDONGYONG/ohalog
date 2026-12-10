# 月間チャレンジ: ひと月のうち REQUIRED_DAYS 日、習慣を達成すると、その月のバッジがもらえる。
# 連続である必要はない。できなかった月は並べない（責めないため）。既にある記録から毎回計算するので、テーブルは持たない。
class MonthlyChallenge
  REQUIRED_DAYS = 12      # 同じ日に何個達成しても「1回」
  MAX_PAST_BADGES = 11    # 今月と合わせて12個まで表示

  Month = Data.define(:date, :days) do
    def earned? = days >= REQUIRED_DAYS
    def number = date.month
    # 進み具合のバー用（100で頭打ち）
    def percent = [ days * 100 / REQUIRED_DAYS, 100 ].min
  end

  def initialize(user, today: Date.current)
    @user = user
    @today = today
  end

  def current = month_for(@today.beginning_of_month)

  # 過去にもらえた月（新しい順）
  def past_badges
    days_by_month.keys.select { |date| date < @today.beginning_of_month }.sort.reverse
                 .map { |date| month_for(date) }.select(&:earned?).first(MAX_PAST_BADGES)
  end

  # 画面に並べる順: 今月が先頭
  def months = [ current, *past_badges ]

  private

  def month_for(date) = Month.new(date: date, days: days_by_month.fetch(date, 0))

  def days_by_month
    @days_by_month ||= @user.routine_logs.where(achieved: true, recorded_on: ..@today).distinct.pluck(:recorded_on)
                            .group_by(&:beginning_of_month).transform_values(&:size)
  end
end
