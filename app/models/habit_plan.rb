# 習慣1件の SMART な計画。目標名・曜日・時間帯は CustomRoutine が持つ。すべて任意。
class HabitPlan < ApplicationRecord
  TEXT_MAX = 100
  TEXT_FIELDS = %i[behavior measure minimum_action reason place].freeze
  MINUTES_RANGE = 1..180
  MINUTE_CHOICES = [ 1, 5, 10, 15, 30, 60 ].freeze

  belongs_to :custom_routine

  validates(*TEXT_FIELDS, length: { maximum: TEXT_MAX })
  validates :daily_minutes, numericality: { only_integer: true, in: MINUTES_RANGE }, allow_nil: true
  validates :custom_routine_id, uniqueness: true
  validate :review_after_start

  private

  def review_after_start
    errors.add(:review_on, :before_start) if starts_on && review_on && review_on <= starts_on
  end
end
