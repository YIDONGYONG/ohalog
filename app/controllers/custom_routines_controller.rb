# 自分のルーティンの作成・編集・削除と、今日のチェック。基本の4つ（RoutinesController）とは別に扱う
class CustomRoutinesController < ApplicationController
  before_action :set_custom_routine, only: %i[edit update destroy check uncheck move step cups]

  def new
    # 下部の「＋」はいつでも押せるので、上限のときは入力させる前に知らせる
    if current_user.custom_routines_full?
      return redirect_to new_goal_path, alert: t("custom_routines.flash.limit", count: current_user.custom_routine_limit)
    end

    @custom_routine = current_user.custom_routines.build(new_defaults)
  end

  def create
    @custom_routine = current_user.custom_routines.build(custom_routine_params)
    @custom_routine.assign_alarm(params[:alarm_on], params[:alarm_first]) if params.key?(:alarm_first)
    if @custom_routine.save
      flash[:fresh_new_habit] = true
      redirect_to routines_path, notice: t("custom_routines.flash.created")
    else
      render :new, status: :unprocessable_entity
    end
  end

  def edit; end

  def update
    @custom_routine.assign_alarm(params[:alarm_on], params[:alarm_first]) if params.key?(:alarm_first)
    if @custom_routine.update(custom_routine_params)
      redirect_to routines_path, notice: t("custom_routines.flash.updated")
    else
      render :edit, status: :unprocessable_entity
    end
  end

  def destroy
    @custom_routine.destroy
    # 一覧の × から消すときは、画面の位置が上に戻らないように、その行だけを取り除く
    return render turbo_stream: removal_streams if params[:in_place] && request.format.turbo_stream?

    redirect_to params[:back_to] == "home" ? root_path : routines_path, status: :see_other, notice: t("custom_routines.flash.destroyed")
  end

  # 並び順を1つ上げる / 下げる（up / down 以外は何もしない）
  def move
    @custom_routine.move!(params[:direction]) if %w[up down].include?(params[:direction])
    redirect_to routines_path(anchor: helpers.dom_id(@custom_routine)), status: :see_other
  end

  # 段階を上げる(next) / 戻す(back)
  def step
    @custom_routine.steps.move!(params[:direction], from: params[:from])
    redirect_to return_path, status: :see_other, notice: t("custom_routines.flash.step_changed")
  end

  # 今日の「できた」。kind=minimum は、最小の行動だけできた日（それ以外は全部できた）
  def check
    was_checked = @custom_routine.checked_on?
    @custom_routine.check!(kind: params[:kind] == "minimum" ? "minimum" : "full")
    # この1回で今日の分が全部そろったら、次の画面で大きく祝う
    flash[:fresh_all_done] = true if !was_checked && all_done_today?
    # 次の画面で、この習慣にだけ達成の演出を出す
    flash[:fresh_custom_routine_id] = @custom_routine.id
    redirect_to return_path, status: :see_other, notice: t("custom_routines.flash.checked")
  end

  # 水を飲んだ杯数。全部飲んだら「できた」になる。画面の位置が動かないように、その場所だけを差し替える
  def cups
    return head :not_found unless @custom_routine.cups_tracker.available?

    was_checked = @custom_routine.checked_on?
    @custom_routine.cups_tracker.set!(params[:count])
    completed = !was_checked && @custom_routine.checked_on?
    all_done = completed && all_done_today?

    respond_to do |format|
      format.turbo_stream do
        flash.now[:fresh_custom_routine_id] = @custom_routine.id if completed
        render turbo_stream: cups_streams(all_done)
      end
      format.html do
        flash[:fresh_custom_routine_id] = @custom_routine.id if completed
        flash[:fresh_all_done] = true if all_done
        redirect_to return_path, status: :see_other
      end
    end
  end

  # 間違えて押したときに、今日の分だけ取り消す
  def uncheck
    @custom_routine.uncheck!
    redirect_to return_path, status: :see_other
  end

  private

  def all_done_today? = TodaySummary.new(current_user).all_done?

  # 押した画面（ホームの大きいカード / ルーティン一覧の行）を差し替え、全部そろったらお祝いを重ねる
  def cups_streams(all_done)
    streams =
      if params[:back_to] == "home"
        [ turbo_stream.replace("today_habit", partial: "static_pages/today_habit", locals: { habit: @custom_routine }) ]
      else
        [ turbo_stream.replace(@custom_routine, partial: "custom_routines/custom_routine",
                                                locals: { custom_routine: @custom_routine, checked: @custom_routine.checked_on? }),
          turbo_stream.replace("routine_summary", partial: "routines/summary", locals: { summary: TodaySummary.new(current_user) }) ]
      end
    streams << turbo_stream.replace("diary_prompt", partial: "diary_entries/prompt") if @custom_routine.checked_on?
    streams << turbo_stream.append_all("body", partial: "routines/celebration") if all_done
    streams
  end

  # 消した行を取り除き、今日の達成の割合と「n / 3」を合わせる
  def removal_streams
    [ turbo_stream.remove(@custom_routine),
      turbo_stream.replace("routine_summary", partial: "routines/summary", locals: { summary: TodaySummary.new(current_user) }),
      turbo_stream.update("custom_routines_count", "#{current_user.custom_routines.count} / #{current_user.custom_routine_limit}") ]
  end

  # ホームや目標の画面から押したときは同じ画面に、それ以外はルーティン一覧のその行に戻る
  def return_path
    return root_path if params[:back_to] == "home"

    plan = @custom_routine.habit_plan if params[:back_to] == "plan"
    plan ? habit_plan_path(plan) : routines_path(anchor: helpers.dom_id(@custom_routine))
  end

  # 作成画面の初期値。おすすめを選んだとき(?preset=water)は、その内容を入れておく。知らないキーは無視する
  def new_defaults
    preset = CustomRoutine::PRESETS[params[:preset].to_s]
    return { icon: CustomRoutine::ICONS.first } unless preset

    preset.merge(name: t("custom_routines.presets.#{params[:preset]}"), preset_key: params[:preset])
  end

  # 他のユーザーのルーティンは触れない（current_user の中からだけ探す）
  def set_custom_routine
    @custom_routine = current_user.custom_routines.find(params[:id])
  end

  def custom_routine_params
    params.require(:custom_routine).permit(:name, :icon, :minutes, :time_of_day, :preset_key, :deadline_on, weekdays: [])
  end
end
