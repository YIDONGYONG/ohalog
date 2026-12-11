# お問い合わせを運営者に届ける。返信ボタンで、本人に返せる
class InquiryMailer < ApplicationMailer
  def inquiry
    @user = params[:user]
    @body = params[:body]
    mail to: Rails.configuration.x.contact_email, reply_to: @user.email, subject: I18n.t("inquiry_mailer.inquiry.subject", locale: :ja)
  end
end
