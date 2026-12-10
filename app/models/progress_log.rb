# その日までの累計の数値
class ProgressLog < ApplicationRecord
  belongs_to :smart_goal

  validates :value, presence: true,
            numericality: { greater_than_or_equal_to: -SmartGoal::VALUE_LIMIT, less_than_or_equal_to: SmartGoal::VALUE_LIMIT, allow_blank: true }
  validates :recorded_at, presence: true, uniqueness: { scope: :smart_goal_id }
  validate :recorded_within_period

  private

  # 開始日より前や、未来の日付には記録できない（期限を過ぎた後の記録はできる）
  def recorded_within_period
    return unless recorded_at && smart_goal&.start_date

    errors.add(:recorded_at, :before_start) if recorded_at < smart_goal.start_date
    errors.add(:recorded_at, :in_future) if recorded_at > Date.current
  end
end
