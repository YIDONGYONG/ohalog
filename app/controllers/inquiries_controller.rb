# お問い合わせ。内容は運営者のメールに届き、返信は本人の登録メールアドレスへ送れる。
# ゲストは返信先がないので、画面ではメールアドレスだけを案内する
class InquiriesController < ApplicationController
  MAX_LENGTH = 2000

  # 大量に送られないように制限する
  rate_limit to: 5, within: 10.minutes, only: :create, with: -> { failed }

  def new; end

  def create
    body = params[:body].to_s.strip
    return redirect_to(new_inquiry_path) if body.blank? || current_user.guest?
    return failed unless Rails.configuration.x.mail_enabled

    begin
      InquiryMailer.with(user: current_user, body: body.first(MAX_LENGTH)).inquiry.deliver_now
    rescue StandardError => e
      Rails.logger.error("inquiry mail failed: #{e.class}")
      return failed
    end
    redirect_to profile_path, notice: t(".sent")
  end

  private

  # 書いた内容は消さずに、メールで送る方法を知らせる
  def failed
    flash.now[:alert] = t("inquiries.create.failed", email: Rails.configuration.x.contact_email)
    render :new, status: :unprocessable_entity
  end
end
