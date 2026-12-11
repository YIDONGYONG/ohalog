# AI を使った記録。回数の上限のためだけに残し、送った内容は持たない
class AiRequest < ApplicationRecord
  belongs_to :user

  validates :kind, presence: true

  scope :steps, -> { where(kind: "steps") }
end
