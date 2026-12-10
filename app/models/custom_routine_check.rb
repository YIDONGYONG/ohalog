# 自分のルーティンを、その日にやった記録（1日1件）
class CustomRoutineCheck < ApplicationRecord
  # full: 基本の行動をした / minimum: 最小の行動をした（どちらも「できた」に数える）
  KINDS = %w[full minimum].freeze

  belongs_to :custom_routine
  validates :kind, inclusion: { in: KINDS }
  validates :checked_on, presence: true, uniqueness: { scope: :custom_routine_id }

  def minimum? = kind == "minimum"
end
