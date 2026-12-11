# 運営者が見る数字。外部の分析サービスは使わず、自分の DB を数える（ゲストは含めない）。
# 「N日後にまた来た」は、登録した日のN日後に出席があった人。その日がまだ終わっていない人は分母に入れない
class ServiceMetrics
  Rate = Data.define(:returned, :total) do
    def percent = total.zero? ? nil : (returned * 100.0 / total).round
  end

  def initialize(today: Date.current)
    @today = today
  end

  def signups = users.count

  def premium_members = users.where("premium_until > ?", Time.current).count

  def returned_after(days)
    cohort = users.pluck(:id, :created_at).filter_map do |id, created_at|
      target = created_at.in_time_zone.to_date + days
      [ id, target ] if target < @today
    end
    attended = Attendance.where(user_id: cohort.map(&:first), attended_on: cohort.map(&:last)).pluck(:user_id, :attended_on).to_set
    Rate.new(returned: cohort.count { |pair| attended.include?(pair) }, total: cohort.size)
  end

  private

  def users = User.where(guest: false)
end
