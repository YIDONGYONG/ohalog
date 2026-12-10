# 質問3つの目標設定。ホームの「目標設定する」から開く
class TinyGoalsController < ApplicationController
  before_action :ensure_room

  def new
    @tiny_goal = TinyGoal.new
  end

  def create
    @tiny_goal = TinyGoal.new(params.require(:tiny_goal).permit(:habit, :step, :cue))
    if (routine = @tiny_goal.save(current_user))
      redirect_to root_path, notice: t("tiny_goals.created", sentence: helpers.tiny_goal_sentence(routine))
    else
      render :new, status: :unprocessable_entity
    end
  end

  private

  # 自分のルーティンには上限があるので、入力させる前に知らせる
  def ensure_room
    return if current_user.custom_routines.count < CustomRoutine::MAX_PER_USER

    redirect_to new_goal_path, alert: t("custom_routines.flash.limit", count: CustomRoutine::MAX_PER_USER)
  end
end
