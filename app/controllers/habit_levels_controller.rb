# 目標の8段階: つくる（作り直す）と、1段階ずつ内容を直す
class HabitLevelsController < ApplicationController
  before_action :set_plan
  before_action :set_level, only: %i[edit update]

  def create
    RoutineLevel.generate_for!(@plan)
    redirect_to habit_plan_path(@plan), status: :see_other, notice: t("habit_levels.flash.created")
  end

  def edit; end

  def update
    if @level.update(level_params)
      redirect_to habit_plan_path(@plan), notice: t("habit_levels.flash.updated")
    else
      render :edit, status: :unprocessable_entity
    end
  end

  private

  # 自分の目標だけ。段階も、その目標のものだけ（どちらも違えば404）
  def set_plan
    @plan = current_user.habit_plans.find(params[:habit_plan_id])
  end

  def set_level
    @level = @plan.custom_routine.levels.find_by!(level_number: params[:level_number])
  end

  def level_params
    params.require(:routine_level).permit(:action_title, :minimum_action, :estimated_minutes, :completion_condition)
  end
end
