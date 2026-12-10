# プロフィール画面。ログアウトの入口をここにまとめる（下部タブの4つ目）
class ProfilesController < ApplicationController
  def show
    @stats = PersonalStats.new(current_user, period: params[:days])
    @month = calendar_month
  end

  private

  # ?month=YYYY-MM。読めない値や未来の月は今月にする
  def calendar_month
    this_month = Date.current.beginning_of_month
    month = Date.strptime(params[:month].to_s, "%Y-%m")
    month > this_month ? this_month : month
  rescue Date::Error
    this_month
  end
end
