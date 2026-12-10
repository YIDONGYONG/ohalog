# ホームの「今日の気分」を記録する
class MoodChecksController < ApplicationController
  def create
    check = MoodCheck.record(current_user, params[:feeling])
    return head :unprocessable_entity unless check.persisted? && check.errors.empty?

    respond_to do |format|
      format.turbo_stream { render turbo_stream: turbo_stream.replace("mood_check", partial: "mood_checks/card", locals: { check: check }) }
      format.html { redirect_to root_path }
    end
  end
end
