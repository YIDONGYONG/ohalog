class CoachMessage < ApplicationRecord
  SOURCES = %w[ai fallback].freeze

  belongs_to :user

  validates :for_date, :body, presence: true
  validates :source, inclusion: { in: SOURCES }
  validates :for_date, uniqueness: { scope: :user_id }

  def ai? = source == "ai"
end
