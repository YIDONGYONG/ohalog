# パスワードを再設定するためのリンク。画面で使っていた言語で送る
class PasswordMailer < ApplicationMailer
  def reset
    user = params[:user]
    I18n.with_locale(params[:locale]) do
      @url = edit_password_reset_url(user.password_reset_token)
      mail to: user.email, subject: t("password_mailer.reset.subject")
    end
  end
end
