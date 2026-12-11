module ApplicationHelper
  # ヘッダー表示用のユーザー名
  # 目標の期限と残りの日数。過ぎていても責めず、日付だけを見せる
  def deadline_text(date, today: Date.current)
    days = (date - today).to_i
    key = days.positive? ? "left" : (days.zero? ? "today" : "past")
    t("goals.deadline_text.#{key}", date: l(date, format: :month_day), count: days)
  end

  # 0時からの分を、時刻の入力欄の形 "09:00" にする（nil は空欄）
  def minutes_to_time(minutes) = minutes && format("%02d:%02d", *minutes.divmod(60))

  # 水のアラームがいつ鳴るかの説明。例: 1時間ごとに8回（9:00〜16:00）
  def water_alarm_summary(first, count)
    times = [ count, (CustomRoutine::MINUTES_PER_DAY - 1 - first) / CustomRoutine::ALARM_INTERVAL_MINUTES + 1 ].min
    last = first + (times - 1) * CustomRoutine::ALARM_INTERVAL_MINUTES
    clock = ->(minutes) { format("%d:%02d", *minutes.divmod(60)) }
    t("custom_routines.alarm.#{times == 1 ? "once" : "hourly"}", count: times, from: clock.(first), to: clock.(last))
  end

  def current_user_name
    return unless current_user

    UserPresenter.new(current_user).full_name
  end

  # 広告枠を出すか。設定が有効で、かつ「広告なし」を持っていないユーザーにだけ出す
  def ad_slots_visible?
    Rails.configuration.x.ad_slots && !current_user&.ad_free? && !current_user&.premium?
  end

  # 「今日・目標・ルーティン・プロフィール」の4画面は、一番上と一番下に広告枠を置く（ログイン中のみ）
  def ad_frame_page?
    return false unless logged_in?

    case controller_name
    when "static_pages", "profiles" then true
    when "visions", "routines" then action_name == "index"
    else false
    end
  end

  # 一番下の広告の大きさ。プロフィールは操作の少ない画面なので、大きい広告にする
  def bottom_ad_size = controller_name == "profiles" ? :rectangle : :banner

  # フラッシュの種類を、.toast のバリアント(CSSクラス)に変換する。未知の種類は成功扱い
  def flash_class(message_type)
    { "notice" => "toast-success", "alert" => "toast-error" }.fetch(message_type.to_s, "toast-success")
  end
end
