# 数値の目標（例: 12/31 までに本を 20 冊）。ペースの計算は PaceLine が担当する
class SmartGoal < ApplicationRecord
  MAX_PER_USER = 10
  TITLE_MAX = 50
  UNIT_MAX = 10
  VALUE_LIMIT = 1_000_000_000 # DB の桁(12,2)に収まる範囲
  MAX_YEARS = 10              # 期間の上限（入力ミスで何百年にもならないように）

  belongs_to :user
  has_many :progress_logs, dependent: :delete_all

  validates :title, presence: true, length: { maximum: TITLE_MAX }
  validates :unit, presence: true, length: { maximum: UNIT_MAX }
  validates :start_value, :target_value, presence: true,
            numericality: { greater_than_or_equal_to: -VALUE_LIMIT, less_than_or_equal_to: VALUE_LIMIT, allow_blank: true }
  validates :start_date, :deadline, presence: true
  validate :target_differs_from_start
  validate :deadline_after_start
  validate :within_limit, on: :create

  # 期限が近い順
  scope :in_order, -> { order(:deadline, :id) }

  def pace(today: Date.current) = PaceLine.new(self, today: today)

  # その日の累計を保存する（同じ日なら上書き）。成功・失敗はレコードの errors で分かる
  def record_progress(value, on: Date.current)
    log = progress_logs.find_or_initialize_by(recorded_at: on)
    log.value = value
    log.save
    log
  end

  private

  def target_differs_from_start
    errors.add(:target_value, :same_as_start) if target_value && target_value == start_value
  end

  def deadline_after_start
    return unless start_date && deadline

    if deadline <= start_date
      errors.add(:deadline, :before_start)
    elsif deadline > start_date + MAX_YEARS.years
      errors.add(:deadline, :too_far, count: MAX_YEARS)
    end
  end

  def within_limit
    errors.add(:base, :limit_reached, count: MAX_PER_USER) if user && user.smart_goals.count >= MAX_PER_USER
  end
end
