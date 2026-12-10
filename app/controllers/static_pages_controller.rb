class StaticPagesController < ApplicationController
  skip_before_action :require_login, only: %i[top]

  # トップページ。ログイン中は「今日」のホーム、未ログインは紹介ページを表示する
  def top
    return unless logged_in?

    # ホームを開いた日は出席。ボタンを押し忘れても数える（同じ日は1回だけ）
    Attendance.check_in!(current_user)
    WeeklyEvaluator.new(current_user).call
    @home = HomePresenter.new(current_user)
  end
end
