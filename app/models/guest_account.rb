# ゲストログイン用の使い捨てユーザーを、サンプルの記録つきで作る。
# 訪問者ごとに別のユーザーにして、他の人の操作が見えないようにする。
class GuestAccount
  TTL = 1.day          # この時間を過ぎたゲストは掃除する
  CLEANUP_LIMIT = 20   # 1回のログインで消す上限（リクエストが長くならないように）
  LEVEL = 3            # タイマーとワンタップの両方を体験できるレベル
  EMAIL_DOMAIN = "guest.ohalog.invalid" # 実在しないドメイン

  # 4つすべてできた日（週の月曜からの日数）。2週続けて3日以上 → 今週レベル2から3へ昇格した状態になる
  TWO_WEEKS_AGO_FULL_DAYS = [ 0, 2, 4 ].freeze
  LAST_WEEK_FULL_DAYS = [ 0, 1, 3, 6 ].freeze
  LAST_WEEK_PARTIAL_DAY = 4  # 一部だけできた日
  THIS_WEEK_FULL_DAYS = 2    # 今週はあと1日で3日になる
  # ホームの「2週間の庭」は最初の記録から14日ごとに区切るので、この日を起点にすると直近14日が表示される
  FIRST_RECORD_DAYS_AGO = HomePresenter::GARDEN_DAYS * 2 - 1

  def self.create!(now: Time.current)
    new(now).create!
  end

  # 1件ずつ destroy すると、DB が遠いときにログインが数十秒止まるので、テーブルごとにまとめて消す
  def self.cleanup!(now: Time.current)
    ids = User.where(guest: true, created_at: ...(now - TTL)).order(:created_at).limit(CLEANUP_LIMIT).ids
    return if ids.empty?

    User.transaction do
      RoutineLog.where(routine_id: Routine.where(user_id: ids)).delete_all
      [ CustomRoutineCheck, HabitPlan, RoutineLevel, LevelChange ].each { |model| model.where(custom_routine_id: CustomRoutine.where(user_id: ids)).delete_all }
      ProgressLog.where(smart_goal_id: SmartGoal.where(user_id: ids)).delete_all
      # users を参照するテーブルは、すべてここに並べる（漏れると外部キー違反で、ゲストログイン全体が失敗する）
      [ Routine, ActivityLog, WeeklyReview, Vision, CustomRoutine, CoachMessage, PushSubscription, SmartGoal, MoodCheck, Attendance, AiRequest, WeeklyInsight, DiaryEntry ].each { |model| model.where(user_id: ids).delete_all }
      User.where(id: ids, guest: true).delete_all
    end
  end

  def initialize(now)
    @now = now
    @today = now.to_date
  end

  def create!
    User.transaction do
      user = create_user
      create_routines_with_logs(user)
      create_reviews(user)
      create_visions(user)
      user
    end
  end

  private

  def create_user
    User.create!(guest: true, last_name: I18n.t("guest_sample.last_name"), first_name: I18n.t("guest_sample.first_name"), locale: I18n.locale.to_s,
                 email: "guest-#{SecureRandom.hex(8)}@#{EMAIL_DOMAIN}",
                 password: SecureRandom.base58(32), level: LEVEL, rest_tickets_refilled_on: @today)
  end

  def create_routines_with_logs(user)
    started_at = (@today - FIRST_RECORD_DAYS_AGO).in_time_zone
    routines = Routine.categories.keys.map do |category|
      user.routines.create!(category: category, current_level: LEVEL, created_at: started_at,
                            last_recorded_on: full_days.max)
    end

    rows = full_days.product(routines).map { |date, routine| log_row(routine, date) }
    rows += routines.first(2).map { |routine| log_row(routine, partial_day) }
    RoutineLog.insert_all!(rows)
  end

  def log_row(routine, date)
    { routine_id: routine.id, recorded_on: date, achieved: true, completed_fully: true }
  end

  def this_monday = @today.beginning_of_week
  def partial_day = this_monday - 7 + LAST_WEEK_PARTIAL_DAY

  # 今日の記録は作らない（訪問者が自分で試せるように）
  def full_days
    @full_days ||= [ @today - FIRST_RECORD_DAYS_AGO ] +
      TWO_WEEKS_AGO_FULL_DAYS.map { |offset| this_monday - 14 + offset } +
      LAST_WEEK_FULL_DAYS.map { |offset| this_monday - 7 + offset } +
      (this_monday...@today).last(THIS_WEEK_FULL_DAYS) # 直近の日にして「数日休んだ」表示にしない
  end

  # 昇格のお知らせがホームに出る状態にする
  def create_reviews(user)
    user.weekly_reviews.create!(week_start: this_monday - 14, clear_days: TWO_WEEKS_AGO_FULL_DAYS.size,
                                outcome: :stayed, level_before: LEVEL - 1, level_after: LEVEL - 1)
    user.weekly_reviews.create!(week_start: this_monday - 7, clear_days: LAST_WEEK_FULL_DAYS.size,
                                outcome: :promoted, level_before: LEVEL - 1, level_after: LEVEL)
  end

  def create_visions(user)
    user.visions.create!(title: I18n.t("guest_sample.vision_title"), content: I18n.t("guest_sample.vision_content"),
                         target_date: @today + 90, top_priority: true)
    user.visions.create!(title: I18n.t("guest_sample.done_title"), content: I18n.t("guest_sample.done_content"),
                         target_date: @today + 30).achieve!
  end
end
