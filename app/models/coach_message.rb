class CoachMessage < ApplicationRecord
  SOURCES = %w[ai fallback].freeze

  belongs_to :user

  validates :for_date, :body, presence: true
  validates :source, inclusion: { in: SOURCES }
  validates :for_date, uniqueness: { scope: %i[user_id locale] }

  def ai? = source == "ai"
end
