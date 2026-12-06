# 登録せずに試せるゲストログイン
class GuestSessionsController < ApplicationController
  skip_before_action :require_login
  # ゲストはユーザーと記録を作るので、連打で増えすぎないように制限する
  rate_limit to: 5, within: 3.minutes, only: :create, with: -> {
    redirect_to login_path, alert: t("guest_sessions.create.throttled")
  }

  def create
    return redirect_to(root_path) if logged_in?

    GuestAccount.cleanup!
    user = GuestAccount.create!
    reset_session # ログイン前のセッションを引き継がない（セッション固定攻撃への対策）
    session[:user_id] = user.id
    redirect_to root_path, notice: t(".success")
  end
end
