# ユーザーが自分で作る習慣。基本の4つ（Routine）と違い、レベルの段階や週ごとの判定はなく、「できた」をチェックするだけ。
# 基本の4つの「全部できた日」や、レベルアップの条件には数えない（既存のルールを変えないため）。
class CustomRoutine < ApplicationRecord
  # 無料で作れる数。プレミアムで増やす想定（決済は未接続）
  MAX_PER_USER = 3
  NAME_MAX = 20
  MINUTES_RANGE = 1..60
  # 選べるアイコン（形は views/custom_routines/_icon で描く）
  ICONS = %w[leaf water heart pen walk star].freeze

  belongs_to :user
  has_many :checks, class_name: "CustomRoutineCheck", dependent: :destroy

  validates :name, presence: true, length: { maximum: NAME_MAX }
  validates :icon, inclusion: { in: ICONS }
  validates :minutes, numericality: { only_integer: true, in: MINUTES_RANGE }, allow_nil: true
  validate :within_limit, on: :create

  scope :in_order, -> { order(:created_at, :id) }

  def checked_on?(date = Date.current) = checks.exists?(checked_on: date)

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

  def within_limit
    return unless user && user.custom_routines.count >= MAX_PER_USER

    errors.add(:base, :limit_reached, count: MAX_PER_USER)
  end
end
