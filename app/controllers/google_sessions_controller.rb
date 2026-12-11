# Google でログイン。ログイン中の人（ゲスト以外）が使うと、そのアカウントに Google を結びつける
class GoogleSessionsController < ApplicationController
  SESSION_KEY = :google_oauth

  skip_before_action :require_login
  rate_limit to: 10, within: 3.minutes, with: -> { redirect_to login_path, alert: t("user_sessions.create.throttled") }

  # Google の画面へ送る。戻ってきたときに照らし合わせる値をセッションに残す
  def create
    google = GoogleOauth.new
    return redirect_to(login_path, alert: t("google_sessions.not_configured")) unless google.configured?

    flow = { "state" => SecureRandom.urlsafe_base64(32), "nonce" => SecureRandom.urlsafe_base64(32), "verifier" => SecureRandom.urlsafe_base64(48) }
    session[SESSION_KEY] = flow
    redirect_to google.authorize_url(redirect_uri: google_callback_url, state: flow["state"], nonce: flow["nonce"], code_verifier: flow["verifier"]),
                allow_other_host: true
  end

  # Google から戻ってきた
  def callback
    claims = verified_claims
    return redirect_to(login_path, alert: t("google_sessions.failure")) unless claims

    account = GoogleAccount.new(claims)
    logged_in? && !current_user.guest? ? link(account) : sign_in(account)
  end

  private

  # このブラウザで始めたログインだけを受け付ける（state が合わなければ nil）。値は1回使ったら捨てる
  def verified_claims
    flow = session.delete(SESSION_KEY)
    return unless flow && params[:state].present? && ActiveSupport::SecurityUtils.secure_compare(params[:state].to_s, flow["state"].to_s)

    GoogleOauth.new.claims(code: params[:code].to_s, redirect_uri: google_callback_url, code_verifier: flow["verifier"], nonce: flow["nonce"])
  end

  def sign_in(account)
    user = account.find_or_create_user(guest: (User.find(current_user.id) if current_user&.guest?))
    return redirect_to(login_path, alert: t("google_sessions.email_taken")) unless user

    reset_session # ログイン前のセッションを引き継がない（セッション固定攻撃への対策）
    session[:user_id] = user.id
    redirect_to root_path, notice: t("user_sessions.create.success")
  end

  def link(account)
    if account.link(current_user)
      redirect_to profile_path, notice: t("google_sessions.linked")
    else
      redirect_to profile_path, alert: t("google_sessions.used_by_other")
    end
  end
end
