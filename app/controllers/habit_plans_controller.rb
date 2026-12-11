# SMART の質問に1つずつ答えて、目標を作る・直す
class HabitPlansController < ApplicationController
  before_action :ensure_room, only: %i[new create]
  before_action :set_plan, only: %i[show edit update]

  def new
    @form = HabitPlanForm.new
  end

  def create
    @form = HabitPlanForm.new(plan_params)
    if @form.save(current_user)
      flash[:fresh_new_habit] = true
      redirect_to habit_plan_path(@form.plan), notice: t("habit_plans.flash.created")
    else
      render :new, status: :unprocessable_entity
    end
  end

  def show; end

  def edit
    @form = HabitPlanForm.for(@plan)
  end

  def update
    @form = HabitPlanForm.for(@plan)
    @form.assign_attributes(plan_params)
    if @form.save(current_user)
      redirect_to habit_plan_path(@plan), notice: t("habit_plans.flash.updated")
    else
      render :edit, status: :unprocessable_entity
    end
  end

  private

  # 自分の目標だけ（他人のIDは404）
  def set_plan
    @plan = current_user.habit_plans.find(params[:id])
  end

  # 目標は自分のルーティンとして保存するので、同じ上限がある。答えさせる前に知らせる
  def ensure_room
    return unless current_user.custom_routines_full?

    redirect_to routines_path, alert: t("custom_routines.flash.limit", count: current_user.custom_routine_limit)
  end

  def plan_params
    params.require(:habit_plan).permit(:title, :time_of_day, *HabitPlanForm::PLAN_FIELDS, weekdays: [])
  end
end
