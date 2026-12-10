# 進み具合の入力。保存後は詳細画面へ戻り、Turbo Frame がグラフと要約だけを差し替える
class ProgressLogsController < ApplicationController
  before_action :set_goal

  # mode=add なら今の累計に足す。それ以外は、入力した数値をそのまま累計にする
  def create
    date = parse_date(params[:recorded_at])
    @log = @goal.record_progress(new_value(date), on: date)
    if @log.errors.empty?
      redirect_to @goal, status: :see_other
    else
      @goal.progress_logs.reload
      render "smart_goals/show", status: :unprocessable_entity
    end
  end

  def destroy
    @goal.progress_logs.find(params[:id]).destroy
    redirect_to @goal, status: :see_other
  end

  private

  def set_goal
    @goal = current_user.smart_goals.find(params[:smart_goal_id])
  end

  def parse_date(text)
    text.present? ? Date.iso8601(text) : Date.current
  rescue Date::Error
    Date.current
  end

  # 数値として読めない入力は nil にして、バリデーションのエラーにする
  def new_value(date)
    amount = BigDecimal(params[:value].to_s.strip, exception: false)
    return nil unless amount&.finite?
    return amount unless params[:mode] == "add"

    base = @goal.progress_logs.where(recorded_at: ..date).order(:recorded_at).last&.value || @goal.start_value
    base + amount
  end
end
