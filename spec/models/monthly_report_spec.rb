require "rails_helper"

RSpec.describe MonthlyReport do
  let(:user) { User.create!(email: "mr@example.com", password: "password1", first_name: "a", last_name: "b") }
  let(:today) { Date.new(2026, 12, 20) }
  let(:month) { Date.new(2026, 12, 1) }

  def log(category, date, achieved: true)
    routine = user.routines.find_or_create_by!(category: category) { |r| r.current_level = 1 }
    routine.logs.create!(recorded_on: date, achieved: achieved)
  end

  def report(**opts) = described_class.new(user, month: month, today: today, **opts)

  it "記録がなければ空で、来月のヒントは「まず1つ」になる" do
    expect(report).to be_empty
    expect(report.next_hint).to eq(:restart)
    expect(report.top_category).to be_nil
  end

  it "回数・迎えた朝・カテゴリ別を数える。休んだ日（未達成）は数えない" do
    log(:exercise, Date.new(2026, 12, 1))
    log(:reading, Date.new(2026, 12, 1))
    log(:exercise, Date.new(2026, 12, 2))
    log(:exercise, Date.new(2026, 12, 3), achieved: false)
    r = report
    expect(r.total_runs).to eq(3)
    expect(r.active_days).to eq(2)
    expect(r.runs_by_category).to include("exercise" => 2, "reading" => 1, "meditation" => 0)
    expect(r.top_category).to eq("exercise")
  end

  it "他の月の記録は数えない" do
    log(:exercise, Date.new(2026, 11, 30))
    expect(report).to be_empty
  end

  it "経過日数は、今月は今日まで・未来の月は0" do
    expect(report.days_elapsed).to eq(20)
    expect(described_class.new(user, month: Date.new(2027, 1, 1), today: today).days_elapsed).to eq(0)
  end

  describe "苦手な曜日" do
    it "経過日数が少ないうちは出さない" do
      log(:exercise, Date.new(2026, 12, 1))
      expect(described_class.new(user, month: month, today: Date.new(2026, 12, 10)).hardest_weekday).to be_nil
    end

    it "全曜日が同じ割合なら、傾向なしとして出さない" do
      (Date.new(2026, 12, 1)..today).each { |d| log(:exercise, d) }
      expect(report.hardest_weekday).to be_nil
    end

    it "達成した日の割合がいちばん低い曜日を返す（0=日曜）" do
      (Date.new(2026, 12, 1)..today).each { |d| log(:exercise, d) unless d.wday == 3 }
      expect(report.hardest_weekday).to eq(3)
      expect(report.next_hint).to eq(:weekday)
    end
  end

  describe "前の月との比較" do
    it "前の月に記録がなければ nil" do
      log(:exercise, Date.new(2026, 12, 1))
      expect(report.active_days_change).to be_nil
    end

    it "前の月の同じ日数と比べた差を返す" do
      [ 1, 2, 3 ].each { |d| log(:exercise, Date.new(2026, 11, d)) }
      [ 1, 2, 3, 4, 5 ].each { |d| log(:exercise, Date.new(2026, 12, d)) }
      expect(report.active_days_change).to eq(2)
    end
  end

  it "タイマーの平均時間を分で返す。記録がなければ nil" do
    expect(report.average_minutes).to be_nil
    at = Time.zone.local(2026, 12, 5, 7, 0)
    ActivityLog.create!(user: user, level: 1, activity_key: "exercise", kind: :timer, target_seconds: 180,
                        actual_seconds: 120, started_at: at, completed_at: at + 120, completed_fully: false)
    expect(report.average_minutes).to eq(2.0)
  end
end
