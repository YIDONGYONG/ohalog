class User < ApplicationRecord
  # パスワードの暗号化と認証
  has_secure_password
  # ユーザーを削除すると、ビジョン・ルーティン(と記録)も一緒に削除される
  has_many :visions, dependent: :destroy
  has_many :routines, dependent: :destroy
  has_many :routine_logs, through: :routines, source: :logs
  has_many :activity_logs, dependent: :destroy
  has_many :weekly_reviews, dependent: :destroy
  has_many :custom_routines, dependent: :destroy
  has_many :habit_plans, through: :custom_routines
  has_many :push_subscriptions, dependent: :destroy
  has_many :coach_messages, dependent: :destroy
  has_many :smart_goals, dependent: :destroy
  has_many :mood_checks, dependent: :destroy
  has_many :attendances, dependent: :destroy
  has_many :ai_requests, dependent: :delete_all
  has_many :weekly_insights, dependent: :delete_all
  has_many :diary_entries, dependent: :delete_all
  validates :level, inclusion: { in: 1..Routine::MAX_LEVEL }
  validates :rest_tickets, numericality: { greater_than_or_equal_to: 0 }

  # 有料プランの期限内か
  def premium?(now = Time.current) = premium_until.present? && premium_until > now

  # 自分のルーティンを作れる数。期限が切れても、作ったものは消さない（新しく増やせないだけ）
  def custom_routine_limit = premium? ? CustomRoutine::PREMIUM_MAX_PER_USER : CustomRoutine::MAX_PER_USER
  def custom_routines_full? = custom_routines.count >= custom_routine_limit

  # レベルは4つのルーティン共通。ユーザーと全ルーティンを一緒に動かす
  def change_level!(new_level)
    new_level = new_level.clamp(1, Routine::MAX_LEVEL)
    transaction do
      update!(level: new_level)
      routines.update_all(current_level: new_level, updated_at: Time.current)
    end
  end

  # 期間内に「始めた全ルーティンを最後までやれた日」が何日あったか
  def clear_days(range)
    total = routines.count
    return 0 if total.zero?

    routine_logs.where(recorded_on: range, achieved: true, completed_fully: true)
                .group(:recorded_on).having("COUNT(*) >= ?", total).count.size
  end

  # これまでに迎えた朝の数（1日でも達成があれば1回。休んでも減らない）
  # 起きる時間を "07:30" の形で返す（未設定なら nil）
  def wake_time = wake_minutes && format("%02d:%02d", *wake_minutes.divmod(60))

  def mornings_count = routine_logs.where(achieved: true).distinct.count(:recorded_on)

  # 何かひとつでもできた日（古い順）。基本の4つと自分で追加した習慣の両方を数える。バッジはこの日で決める
  def practiced_dates
    basic = routine_logs.where(achieved: true).distinct.pluck(:recorded_on)
    own = CustomRoutineCheck.joins(:custom_routine).where(custom_routines: { user_id: id }).distinct.pluck(:checked_on)
    (basic | own).sort
  end

  # その日に、何かひとつでもできたか
  def practiced_on?(date)
    routine_logs.exists?(achieved: true, recorded_on: date) ||
      CustomRoutineCheck.joins(:custom_routine).exists?(custom_routines: { user_id: id }, checked_on: date)
  end

  # 4つのルーティンを、今日すべて達成したか（お祝いの演出に使う）
  def cleared_all_today?
    routines.count == Routine.categories.size &&
      routine_logs.where(recorded_on: Date.current, achieved: true).count == Routine.categories.size
  end

  validates :password, length: { minimum: 8 }, if: -> { new_record? || changes[:password_digest] }
  validates :first_name, presence: true, length: { maximum: 255 }
  # 登録で聞くのは呼び名（first_name）だけ。姓は、以前の登録と Google からの値のために残す
  before_validation { self.last_name = last_name.to_s }
  validates :last_name, length: { maximum: 255 }
  validates :email, presence: true, uniqueness: true, format: { with: URI::MailTo::EMAIL_REGEXP }
end
