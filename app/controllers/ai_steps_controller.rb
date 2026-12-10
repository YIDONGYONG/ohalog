# 自分で作った習慣を、AI で小さな段階に分ける
class AiStepsController < ApplicationController
  def create
    routine = current_user.custom_routines.find(params[:id])
    # おすすめから作った習慣には、はじめから段階がある
    return head :not_found if routine.preset_key.present?

    result = AiStepGenerator.new(current_user).call(routine)
    path = edit_custom_routine_path(routine, anchor: "ai-steps")
    if result == :ok
      redirect_to path, status: :see_other, notice: t("ai_steps.created")
    else
      redirect_to path, status: :see_other, alert: t("ai_steps.#{result}")
    end
  end
end
