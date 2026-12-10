# 今日の気分（5段階）。1日1件で、選び直すと上書きする。
class MoodCheck < ApplicationRecord
  belongs_to :user
  enum :feeling, { very_bad: 1, bad: 2, okay: 3, good: 4, great: 5 }, validate: true

  validates :checked_on, presence: true, uniqueness: { scope: :user_id }

  def self.record(user, feeling, date: Date.current)
    check = user.mood_checks.find_or_initialize_by(checked_on: date)
    check.feeling = feeling
    check.save
    check
  end
end
