# 起きる時間の設定（本人）と、定期実行からの呼び出し口（合言葉つき）
class RemindersController < ApplicationController
  skip_before_action :require_login, only: :create
  skip_forgery_protection only: :create

  # 外部の定期実行（10分おき程度）が呼ぶ。合言葉が未設定・不一致なら存在しないふりをする
  def create
    token = ENV["REMINDER_TOKEN"].to_s
    given = request.headers["X-Reminder-Token"].to_s
    return head :not_found if token.blank? || !ActiveSupport::SecurityUtils.secure_compare(given, token)

    render json: { sent: MorningReminder.new.call + WaterReminder.new.call }
  end

  # 起きる時間を設定する。空にすると通知しない
  def update
    current_user.update!(wake_minutes: parse_minutes(params[:wake_time]))
    redirect_to profile_path, status: :see_other, notice: t("reminders.saved")
  end

  private

  # "07:30" → 450。空や不正な形式は nil（通知なし）
  def parse_minutes(text)
    match = text.to_s.match(/\A([01]\d|2[0-3]):([0-5]\d)\z/)
    match && (match[1].to_i * 60 + match[2].to_i)
  end
end
