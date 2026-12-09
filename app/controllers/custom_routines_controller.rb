# 自分のルーティンの作成・編集・削除と、今日のチェック。基本の4つ（RoutinesController）とは別に扱う
class CustomRoutinesController < ApplicationController
  before_action :set_custom_routine, only: %i[edit update destroy check uncheck move]

  def new
    @custom_routine = current_user.custom_routines.build(icon: CustomRoutine::ICONS.first)
  end

  def create
    @custom_routine = current_user.custom_routines.build(custom_routine_params)
    if @custom_routine.save
      redirect_to routines_path, notice: t("custom_routines.flash.created")
    else
      render :new, status: :unprocessable_entity
    end
  end

  def edit; end

  def update
    if @custom_routine.update(custom_routine_params)
      redirect_to routines_path, notice: t("custom_routines.flash.updated")
    else
      render :edit, status: :unprocessable_entity
    end
  end

  def destroy
    @custom_routine.destroy
    redirect_to routines_path, status: :see_other, notice: t("custom_routines.flash.destroyed")
  end

  # 並び順を1つ上げる / 下げる（up / down 以外は何もしない）
  def move
    @custom_routine.move!(params[:direction]) if %w[up down].include?(params[:direction])
    redirect_to routines_path(anchor: helpers.dom_id(@custom_routine)), status: :see_other
  end

  # 今日の「できた」
  def check
    @custom_routine.check!
    redirect_to routines_path(anchor: helpers.dom_id(@custom_routine)), status: :see_other, notice: t("custom_routines.flash.checked")
  end

  # 間違えて押したときに、今日の分だけ取り消す
  def uncheck
    @custom_routine.uncheck!
    redirect_to routines_path(anchor: helpers.dom_id(@custom_routine)), status: :see_other
  end

  private

  # 他のユーザーのルーティンは触れない（current_user の中からだけ探す）
  def set_custom_routine
    @custom_routine = current_user.custom_routines.find(params[:id])
  end

  def custom_routine_params
    params.require(:custom_routine).permit(:name, :icon, :minutes, :time_of_day, weekdays: [])
  end
end
