# 目標設定: 人気の習慣から1つ選び、期限を決めて始める。下部タブの「目標」と、ホームの「目標設定する」から開く
class GoalsController < ApplicationController
  # ?habit= がなければ一覧、あれば期限を決める画面。一覧は「目標」タブなので、上限でもいつでも開ける
  def new
    @key = params[:habit].to_s
    return unless CustomRoutine::GOAL_PRESETS.key?(@key)
    return redirect_full if full?

    @routine = build_routine(@key)
    render :deadline
  end

  def create
    @key = params[:habit].to_s
    return redirect_to(new_goal_path) unless CustomRoutine::GOAL_PRESETS.key?(@key)

    # 同じ目標を二重に作らない（連打や、戻ってもう一度押した場合）
    if (existing = current_user.custom_routines.find_by(preset_key: @key))
      return redirect_to routines_path(anchor: helpers.dom_id(existing))
    end

    return redirect_full if full?

    @routine = build_routine(@key)
    @routine.deadline_on = params[:deadline_on].presence unless params[:skip_deadline]
    if @routine.save
      redirect_to routines_path(anchor: helpers.dom_id(@routine)), notice: t("goals.created", name: @routine.name)
    else
      render :deadline, status: :unprocessable_entity
    end
  end

  private

  def build_routine(key)
    current_user.custom_routines.build(name: t("goals.habits.#{key}"), preset_key: key, icon: CustomRoutine::GOAL_PRESETS[key][:icon])
  end

  # 自分のルーティンには上限があるので、期限を入力させる前に知らせる
  def full? = current_user.custom_routines.count >= CustomRoutine::MAX_PER_USER

  def redirect_full
    redirect_to routines_path, alert: t("custom_routines.flash.limit", count: CustomRoutine::MAX_PER_USER)
  end
end
