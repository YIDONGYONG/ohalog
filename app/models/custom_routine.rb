# ユーザーが自分で作る習慣。基本の4つ（Routine）と違い、レベルの段階や週ごとの判定はなく、「できた」をチェックするだけ。
# 基本の4つの「全部できた日」や、レベルアップの条件には数えない（既存のルールを変えないため）。
class CustomRoutine < ApplicationRecord
  # 無料で作れる数。プレミアムで増やす想定（決済は未接続）
  MAX_PER_USER = 3
  NAME_MAX = 20
  MINUTES_RANGE = 1..60
  # 選べるアイコン（形は views/custom_routines/_icon で描く）
  ICONS = %w[leaf water heart pen walk star].freeze
  # やる曜日。Date#wday と同じ（0=日曜 … 6=土曜）。既定は毎日
  WEEKDAYS = (0..6).to_a.freeze

  belongs_to :user
  has_many :checks, class_name: "CustomRoutineCheck", dependent: :destroy

  validates :name, presence: true, length: { maximum: NAME_MAX }
  validates :icon, inclusion: { in: ICONS }
  validates :minutes, numericality: { only_integer: true, in: MINUTES_RANGE }, allow_nil: true
  validates :weekdays, presence: true
  validate :weekdays_in_range
  validate :within_limit, on: :create
  before_validation :normalize_weekdays

  scope :in_order, -> { order(:created_at, :id) }

  def checked_on?(date = Date.current) = checks.exists?(checked_on: date)

  # この日にやる習慣か（やらない曜日は「今日はお休み」として見せる）
  def active_on?(date = Date.current) = weekdays.include?(date.wday)

  # 毎日やる習慣か（表示で曜日を省くため）
  def every_day? = weekdays.sort == WEEKDAYS

  # 今日のチェック。すでにあれば何もしない（二重に押しても1回）
  def check!(date = Date.current)
    checks.find_or_create_by!(checked_on: date)
  rescue ActiveRecord::RecordNotUnique
    checks.find_by(checked_on: date)
  end

  def uncheck!(date = Date.current)
    checks.where(checked_on: date).destroy_all
  end

  private

  # フォームからは文字列で届くので、整数に直して重複を除き、並べておく（空欄は取り除く）
  def normalize_weekdays
    self.weekdays = Array(weekdays).reject(&:blank?).map(&:to_i).uniq.sort
  end

  def weekdays_in_range
    errors.add(:weekdays, :inclusion) unless (weekdays - WEEKDAYS).empty?
  end

  def within_limit
    return unless user && user.custom_routines.count >= MAX_PER_USER

    errors.add(:base, :limit_reached, count: MAX_PER_USER)
  end
end
