# 質問3つの目標設定。ホームの「目標設定する」から開く
class TinyGoalsController < ApplicationController
  before_action :ensure_room

  def new
    @tiny_goal = TinyGoal.new
  end

  def create
    @tiny_goal = TinyGoal.new(params.require(:tiny_goal).permit(:habit, :step, :cue))
    if (routine = @tiny_goal.save(current_user))
      flash[:fresh_new_habit] = true
      redirect_to root_path, notice: t("tiny_goals.created", sentence: helpers.tiny_goal_sentence(routine))
    else
      render :new, status: :unprocessable_entity
    end
  end

  private

  # 自分のルーティンには上限があるので、入力させる前に知らせる
  def ensure_room
    return unless current_user.custom_routines_full?

    redirect_to new_goal_path, alert: t("custom_routines.flash.limit", count: current_user.custom_routine_limit)
  end
end
