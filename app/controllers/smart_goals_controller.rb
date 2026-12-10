# 数値の目標とペースライン
class SmartGoalsController < ApplicationController
  before_action :set_goal, only: %i[show edit update destroy]

  def index
    @goals = current_user.smart_goals.in_order.includes(:progress_logs)
  end

  def show; end

  def new
    @goal = current_user.smart_goals.new(start_value: 0, start_date: Date.current, deadline: Date.current + 30)
  end

  def create
    @goal = current_user.smart_goals.new(goal_params)
    if @goal.save
      redirect_to @goal, notice: t("smart_goals.flash.created")
    else
      render :new, status: :unprocessable_entity
    end
  end

  def edit; end

  def update
    if @goal.update(goal_params)
      redirect_to @goal, notice: t("smart_goals.flash.updated")
    else
      render :edit, status: :unprocessable_entity
    end
  end

  def destroy
    @goal.destroy
    redirect_to smart_goals_path, status: :see_other, notice: t("smart_goals.flash.destroyed")
  end

  private

  # 自分の目標だけ（他人のIDは404）
  def set_goal
    @goal = current_user.smart_goals.find(params[:id])
  end

  def goal_params
    params.require(:smart_goal).permit(:title, :start_value, :target_value, :unit, :start_date, :deadline)
  end
end
