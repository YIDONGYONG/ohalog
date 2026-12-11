module SmartGoalsHelper
  # 1234.50 → "1,234.5"、3.0 → "3"
  def pace_number(value, precision: 2)
    number_with_precision(value, precision: precision, strip_insignificant_zeros: true, delimiter: ",")
  end

  def pace_amount(value, unit) = "#{pace_number(value)} #{unit}"

  # 状態ごとの色: 順調・達成は緑、遅れ・期限切れはオレンジ系、開始前は控えめ
  def pace_tone(status)
    case status
    when :ahead, :achieved then "bg-sage-tint text-sage-deep"
    when :behind, :overdue then "bg-danger-soft text-danger"
    else "bg-surface-muted text-ink-muted"
    end
  end

  # 目安との差を一言で（例: 「目安より 3.5 km 先へ」「目安まであと 2 冊」）
  def pace_difference_text(pace)
    key = pace.lead >= 0 ? "ahead" : "behind"
    t("smart_goals.difference.#{key}", amount: pace_amount(pace.lead.abs, pace.goal.unit))
  end

  # 要約バッジ用の差（例: "+3.5 km" / "-2 冊"）。開始前は比べないので "—"
  def pace_signed_difference(pace)
    return "—" if pace.upcoming?

    "#{"+" if pace.difference.positive?}#{pace_amount(pace.difference, pace.goal.unit)}"
  end

  # 状態に合わせた一言
  def pace_message(pace)
    case pace.status
    when :achieved then t("smart_goals.message.achieved")
    when :upcoming then t("smart_goals.message.upcoming", date: l(pace.goal.start_date, format: :month_day))
    when :overdue then t("smart_goals.message.overdue", amount: pace_amount(pace.remaining_amount, pace.goal.unit))
    else [ pace_difference_text(pace), t("smart_goals.message.days_left", count: pace.remaining_days) ].join(t("ui.list_separator"))
    end
  end
end
