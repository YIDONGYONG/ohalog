class ApplicationController < ActionController::Base
  # 全コントローラ共通: ログイン判定とログイン必須の制御
  helper_method :logged_in?, :current_user
  # ログインの確認で出すお知らせも訳せるように、言語を最初に決める
  around_action :switch_locale
  before_action :require_login
  before_action :refresh_premium
  before_action :prepare_premium_offer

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

  # 画面の言語。本人が選んだもの、なければブラウザの設定に合わせる。通知を同じ言語で送れるように保存する
  def switch_locale(&)
    locale = LocaleChoice.resolve(saved: cookies[:locale].presence || current_user&.locale, accept_language: request.headers["Accept-Language"])
    current_user.update_columns(locale: locale) if current_user && current_user.locale != locale
    I18n.with_locale(locale, &)
  end

  # 定期購入が自動更新されていれば、期限を延ばす（期限が切れたときだけ問い合わせる）
  def refresh_premium
    PremiumSubscription.new(current_user).refresh_if_lapsed if current_user&.play_purchase_token
  end

  # はじめての習慣を作ったあと、次に開いた画面で一度だけ体験を案内する。
  # Turbo の先読みは本人が見ていないので数えない。プレミアムの画面では重ねて出さない
  def prepare_premium_offer
    return unless request.get? && request.format.html? && current_user && controller_name != "premiums"
    return if [ request.headers["X-Sec-Purpose"], request.headers["Sec-Purpose"] ].any? { |value| value.to_s.include?("prefetch") }
    return if turbo_frame_request?

    offer = PremiumOffer.new(current_user)
    return unless offer.due?

    offer.shown!
    @show_premium_offer = true
  end

  # 未ログインならログイン画面へ移動する
  def require_login
    redirect_to login_path unless logged_in?
  end
end
