class StaticPagesController < ApplicationController
  skip_before_action :require_login, only: %i[top]

  # トップページ。ログイン中は「今日」のホーム、未ログインは紹介ページを表示する
  def top
    return unless logged_in?

    # ホームを開いた日は出席。ボタンを押し忘れても数える（同じ日は1回だけ）
    Attendance.check_in!(current_user)
    WeeklyEvaluator.new(current_user).call
    @home = HomePresenter.new(current_user)
    @stats = PersonalStats.new(current_user)
    @month = calendar_month
    prompt = ReviewPrompt.new(current_user)
    # 体験の案内と重ねない
    if !@show_premium_offer && prompt.due?
      prompt.shown!
      @ask_review = true
    end
  end

  private

  # カレンダーに出す月（?month=YYYY-MM）。読めない値や未来の月は今月にする
  def calendar_month
    this_month = Date.current.beginning_of_month
    month = Date.strptime(params[:month].to_s, "%Y-%m")
    month > this_month ? this_month : month
  rescue Date::Error
    this_month
  end
end
