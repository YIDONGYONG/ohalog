# 月間の振り返り。?month=YYYY-MM で月を切り替える
class MonthlyReportsController < ApplicationController
  def show
    @report = MonthlyReport.new(current_user, month: requested_month)
  end

  private

  # 不正な値・未来の月・登録より前の月は、範囲内に丸める
  def requested_month
    current = Date.current.beginning_of_month
    earliest = current_user.created_at.to_date.beginning_of_month
    month = Date.strptime(params[:month].to_s, "%Y-%m")
    month.clamp(earliest, current)
  rescue ArgumentError
    current
  end
end
