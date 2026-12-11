# 新しい習慣: 人気の習慣から1つ選び、始める段階・いつやるか・期限を決めて始める。下部タブの「目標」と、ホームの「目標設定する」から開く
class GoalsController < ApplicationController
  # ?habit= がなければ一覧、あれば段階などを決める画面。一覧は「目標」タブなので、上限でもいつでも開ける
  def new
    @key = params[:habit].to_s
    return unless CustomRoutine::STAGED_PRESETS.key?(@key)
    return redirect_full if full?

    @routine = build_routine(@key)
    # 水の習慣は、アラームを ON にした状態から選んでもらう
    @routine.alarm_times = [ CustomRoutine::DEFAULT_FIRST_ALARM ] if @routine.cups_tracker.available?
    render :deadline
  end

  def create
    @key = params[:habit].to_s
    return redirect_to(new_goal_path) unless CustomRoutine::STAGED_PRESETS.key?(@key)

    # 同じ目標を二重に作らない（連打や、戻ってもう一度押した場合）
    if (existing = current_user.custom_routines.find_by(preset_key: @key))
      return redirect_to routines_path(anchor: helpers.dom_id(existing))
    end

    return redirect_full if full?

    @routine = build_routine(@key)
    @routine.step = chosen_step(@routine)
    # 水の習慣は期限の代わりにアラームを決める
    if @routine.cups_tracker.available?
      @routine.assign_alarm(params[:alarm_on], params[:alarm_first]) unless params[:skip_alarm]
    elsif !params[:skip_deadline]
      @routine.deadline_on = params[:deadline_on].presence
    end
    if @routine.save
      redirect_to root_path, notice: t("goals.created", name: @routine.name)
    else
      render :deadline, status: :unprocessable_entity
    end
  end

  private

  def build_routine(key)
    current_user.custom_routines.build(name: t("goals.habits.#{key}"), preset_key: key, icon: CustomRoutine::STAGED_PRESETS[key][:icon])
  end

  # 本人が選んだ、始める段階。ない番号なら最初から
  def chosen_step(routine)
    step = params[:step].to_i
    step.between?(1, routine.steps.max) ? step : 1
  end

  # 自分のルーティンには上限があるので、期限を入力させる前に知らせる
  def full? = current_user.custom_routines_full?

  def redirect_full
    # ルーティン画面へは移さず、新しい習慣の画面にとどまって知らせる
    redirect_to new_goal_path, alert: t("custom_routines.flash.limit", count: current_user.custom_routine_limit)
  end
end
