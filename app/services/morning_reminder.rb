# 起きる時間に合わせて、朝の通知を送る。外から定期的に呼ばれる（無料サーバーは眠るので、外部の定期実行が起こす）。
#   1回目: 起きる時間になったら「今日の一歩」を知らせる
#   2回目: 1時間たっても何も記録がなければ、責めずにもう一度だけ知らせる
# すでに今日の習慣を1つでも記録していたら、送らない。時刻は引数で渡せる（テストで固定するため）。
class MorningReminder
  # 呼び出しの間隔より広い「送ってよい時間帯」。呼び出しが多少ずれても、取りこぼさない
  WINDOW_MINUTES = 30
  FOLLOW_UP_AFTER_MINUTES = 60
  NOTIFICATION_PATH = "/routines".freeze

  def initialize(now: Time.current, sender: PushSender.new)
    @now = now.in_time_zone
    @sender = sender
  end

  # 送った人数を返す
  def call
    return 0 unless PushSender.configured?

    User.where.not(wake_minutes: nil).joins(:push_subscriptions).distinct.includes(:push_subscriptions).count { |user| remind(user) }
  end

  private

  def remind(user)
    kind = due_kind(user)
    return false unless kind
    return false if recorded_today?(user)

    delivered = I18n.with_locale(user.locale.presence || I18n.default_locale) do
      user.push_subscriptions.map do |subscription|
        @sender.deliver(subscription, title: I18n.t("reminders.title"), body: I18n.t("reminders.#{kind}"), path: NOTIFICATION_PATH)
      end.any?
    end
    user.update_columns(kind == :first ? { reminded_on: today } : { followed_up_on: today }) if delivered
    delivered
  end

  # 基本のルーティンでも、自分で追加した習慣でも、今日1つでも記録していれば知らせない
  def recorded_today?(user)
    user.routines.exists?(last_recorded_on: today) ||
      CustomRoutineCheck.joins(:custom_routine).exists?(custom_routines: { user_id: user.id }, checked_on: today)
  end

  # いま送るべき通知の種類（なければ nil）
  def due_kind(user)
    minutes = user.wake_minutes
    return :first if in_window?(minutes) && user.reminded_on != today
    return :follow_up if in_window?(minutes + FOLLOW_UP_AFTER_MINUTES) && user.followed_up_on != today

    nil
  end

  def in_window?(start_minutes) = (start_minutes...(start_minutes + WINDOW_MINUTES)).cover?(now_minutes)
  def now_minutes = @now.seconds_since_midnight / 60
  def today = @now.to_date
end
