# ホーム右上の稲妻ボタンで、今日の出席を記録する
class AttendancesController < ApplicationController
  def create
    Attendance.check_in!(current_user)

    respond_to do |format|
      format.turbo_stream { render turbo_stream: turbo_stream.replace("attendance", partial: "attendances/button", locals: { user: current_user }) }
      format.html { redirect_to root_path }
    end
  end
end
