# 先週のふりかえりの文章。source は "ai"（AI が書いた）か "fallback"（定型文）
class WeeklyInsight < ApplicationRecord
  belongs_to :user

  validates :week_start, :body, :source, presence: true

  def ai? = source == "ai"
end
