# 段階を移った記録（上げた・戻した）
class LevelChange < ApplicationRecord
  belongs_to :custom_routine

  validates :from_level, :to_level, inclusion: { in: RoutineLevel::NUMBERS }
  validates :changed_on, presence: true
end
