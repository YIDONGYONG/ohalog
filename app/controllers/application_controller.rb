class ApplicationController < ActionController::Base
  # 全コントローラ共通: ログイン判定とログイン必須の制御
  helper_method :logged_in?, :current_user
  before_action :require_login
  before_action :refresh_premium

  # ログイン中かどうか
  def logged_in?
    !!current_user
  end

  # セッションを破棄してログアウトする
  def logout
    session[:user_id] = nil
    @current_user = nil
  end

  # ログイン中のユーザーを返す
  def current_user
    @current_user ||= User.find_by(id: session[:user_id]) if session[:user_id]
  end

  private

  # 定期購入が自動更新されていれば、期限を延ばす（期限が切れたときだけ問い合わせる）
  def refresh_premium
    PremiumSubscription.new(current_user).refresh_if_lapsed if current_user&.play_purchase_token
  end

  # 未ログインならログイン画面へ移動する
  def require_login
    redirect_to login_path unless logged_in?
  end
end
