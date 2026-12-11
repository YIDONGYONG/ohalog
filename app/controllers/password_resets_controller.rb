# パスワードの再設定。登録したメールアドレスに、15分だけ使えるリンクを送る（Rails の has_secure_password のトークン）。
# 一度パスワードを変えると、そのリンクはもう使えない
class PasswordResetsController < ApplicationController
  skip_before_action :require_login
  rate_limit to: 5, within: 3.minutes, only: :create, with: -> {
    redirect_to new_password_reset_path, alert: t("user_sessions.create.throttled")
  }
  before_action :set_user, only: %i[edit update]

  def new; end

  def create
    unless Rails.configuration.x.mail_enabled
      return redirect_to new_password_reset_path, alert: t("inquiries.create.failed", email: Rails.configuration.x.contact_email)
    end

    user = User.find_by(email: params[:email].to_s.strip)
    PasswordMailer.with(user: user, locale: I18n.locale.to_s).reset.deliver_later if user && !user.guest?
    # 登録があるかどうかは、画面からは分からないようにする
    redirect_to login_path, notice: t(".sent")
  end

  def edit; end

  def update
    # 空のパスワードは has_secure_password が無視して「成功」になるので、先に確かめる
    if params[:password].present? && @user.update(password: params[:password])
      reset_session
      redirect_to login_path, notice: t(".changed"), status: :see_other
    else
      @user.errors.add(:password, :blank) if params[:password].blank?
      render :edit, status: :unprocessable_entity
    end
  end

  private

  def set_user
    @user = User.find_by_password_reset_token(params[:token])
    redirect_to new_password_reset_path, alert: t("password_resets.invalid") unless @user
  end
end
