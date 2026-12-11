# 水の習慣のアラーム。設定した時刻になったら、残りの杯数を通知する。目標まで飲んだ日は、もう送らない。
# MorningReminder と同じく外部の定期実行から呼ばれる。時刻は引数で渡せる（テストで固定するため）。
class WaterReminder
  def initialize(now: Time.current, sender: PushSender.new)
    @now = now.in_time_zone
    @sender = sender
  end

  # 通知した習慣の数を返す
  def call
    return 0 unless PushSender.configured?

    CustomRoutine.where("cardinality(alarm_times) > 0").includes(user: :push_subscriptions).count { |routine| remind(routine) }
  end

  private

  def remind(routine)
    return false unless routine.cups_tracker.available? && routine.active_on?(today) && due?(routine)
    return false if routine.checked_on?(today)

    delivered = I18n.with_locale(routine.user.locale.presence || I18n.default_locale) do
      routine.user.push_subscriptions.map do |subscription|
        @sender.deliver(subscription, title: routine.name, body: body(routine.cups_tracker), path: "/routines")
      end.any?
    end
    routine.update_columns(alarmed_at: @now) if delivered
    delivered
  end

  # いまがアラームの時間帯で、その時刻の分をまだ送っていない
  def due?(routine)
    routine.hourly_alarm_times.any? do |minutes|
      start = @now.beginning_of_day + minutes.minutes
      @now >= start && @now < start + MorningReminder::WINDOW_MINUTES.minutes &&
        (routine.alarmed_at.nil? || routine.alarmed_at < start)
    end
  end

  def body(cups)
    count = cups.count(today)
    key = count.zero? ? "drink" : "left"
    I18n.t("custom_routines.alarm.#{key}", count_cups: count, target: cups.target, left: cups.target - count)
  end

  def today = @now.to_date
end
