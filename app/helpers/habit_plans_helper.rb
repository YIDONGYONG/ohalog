module HabitPlansHelper
  # 確認画面に並べる項目。順番は質問の順（[項目, SMARTの文字, 質問の番号]）
  SUMMARY_ROWS = [
    [ :title, nil, 0 ], [ :behavior, "S", 1 ], [ :measure, "M", 2 ], [ :daily_minutes, "A", 3 ], [ :minimum_action, "A", 4 ],
    [ :reason, "R", 5 ], [ :weekdays, nil, 6 ], [ :time_of_day, nil, 7 ], [ :place, nil, 8 ], [ :starts_on, "T", 9 ], [ :review_on, "T", 9 ]
  ].freeze

  # 保存した計画の1項目を、画面の文にする（空なら nil）
  def habit_plan_value(plan, field)
    routine = plan.custom_routine
    case field
    when :title then routine.name
    when :weekdays then routine.every_day? ? t("habit_plans.every_day") : routine.weekdays.map { |wday| t("custom_routines.weekday_names")[wday] }.join(t("ui.list_separator"))
    when :time_of_day then t("custom_routines.times_of_day.#{routine.time_of_day}")
    when :daily_minutes then plan.daily_minutes && t("habit_plans.minutes", count: plan.daily_minutes)
    when :starts_on, :review_on then plan[field] && l(plan[field], format: :long_date)
    else plan[field].presence
    end
  end
end
