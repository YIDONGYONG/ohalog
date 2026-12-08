# 自分のルーティンを、その日にやった記録（1日1件）
class CustomRoutineCheck < ApplicationRecord
  belongs_to :custom_routine
  validates :checked_on, presence: true, uniqueness: { scope: :custom_routine_id }
end
