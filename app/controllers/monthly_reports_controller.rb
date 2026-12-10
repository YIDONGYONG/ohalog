# 月間の振り返り。?month=YYYY-MM で月を切り替える
class MonthlyReportsController < ApplicationController
  # 月のカードを、選んでいる月の前後に何枚並べるか
  MONTHS_EACH_SIDE = 2

  def show
    @report = MonthlyReport.new(current_user, month: requested_month)
    @months = (-MONTHS_EACH_SIDE..MONTHS_EACH_SIDE).map { |offset| @report.month_start >> offset }
  end

  private

  # 不正な値・未来の月・選べない昔の月は、範囲内に丸める。今年の1月からと、登録した月からは選べる
  def requested_month
    current = Date.current.beginning_of_month
    earliest = [ current_user.created_at.to_date.beginning_of_month, current.beginning_of_year ].min
    @selectable = earliest..current
    Date.strptime(params[:month].to_s, "%Y-%m").clamp(@selectable.begin, current)
  rescue ArgumentError
    current
  end
end
