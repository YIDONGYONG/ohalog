require "rails_helper"

RSpec.describe PaceLine do
  let(:user) { User.create!(email: "pace@example.com", password: "password1", first_name: "a", last_name: "b") }
  let(:start) { Date.current - 10 }
  # 100日で 0 → 200。1日あたり2が基準
  let(:goal) { user.smart_goals.create!(title: "走る", start_value: 0, target_value: 200, unit: "km", start_date: start, deadline: start + 100) }

  def log(value, date = Date.current) = goal.progress_logs.create!(value: value, recorded_at: date)
  def pace(today = Date.current) = described_class.new(goal.reload, today: today)

  it "今日の目安・差・1日の必要量を計算する" do
    log(23.5)
    expect(pace).to have_attributes(total_days: 100, elapsed_days: 10, expected_value: 20.0, difference: 3.5, status: :ahead, progress_percent: 12)
    expect(pace.required_daily).to be_within(0.001).of((200 - 23.5) / 90)
  end

  it "目安ちょうどは順調、下回れば遅れ" do
    log(20)
    expect(pace.status).to eq :ahead
    goal.record_progress(18)
    expect(pace).to have_attributes(difference: -2.0, status: :behind)
  end

  it "記録がなければ、現在値は開始値" do
    expect(pace.current_value).to eq 0.0
  end

  it "開始前: 経過は0日で、必要量は全期間で割る" do
    before_start = pace(start - 5)
    expect(before_start).to have_attributes(elapsed_days: 0, expected_value: 0.0, status: :upcoming, remaining_days: 100, required_daily: 2.0)
  end

  it "期限の当日は、残り全部が今日の量（0で割らない）" do
    expect(pace(goal.deadline)).to have_attributes(remaining_days: 0, required_daily: 200.0)
  end

  it "期限を過ぎたら、経過は頭打ちで、必要量は出さない" do
    after = pace(goal.deadline + 30)
    expect(after).to have_attributes(elapsed_days: 100, expected_value: 200.0, status: :overdue, remaining_days: 0, required_daily: nil)
  end

  it "目標を超えたら達成。達成率は100を超えてよく、残りは0" do
    log(250)
    expect(pace).to have_attributes(status: :achieved, progress_percent: 125, remaining_amount: 0.0, required_daily: nil)
  end

  it "開始日と期限が同じでも0で割らない" do
    goal.deadline = goal.start_date
    expect(described_class.new(goal).total_days).to eq 1
    expect { described_class.new(goal).expected_value }.not_to raise_error
  end

  it "減らす目標（体重など）は、目安より少ないほうが順調" do
    diet = user.smart_goals.create!(title: "減量", start_value: 70, target_value: 60, unit: "kg", start_date: start, deadline: start + 100)
    diet.record_progress(68)
    expect(diet.pace).to have_attributes(expected_value: 69.0, difference: -1.0, status: :ahead, progress_percent: 20)
    diet.record_progress(59)
    expect(diet.reload.pace.status).to eq :achieved
  end

  it "グラフの座標は、超過した記録があっても枠の中に収まる" do
    log(500)
    chart = PaceChart.new(pace)
    chart.actual_points.each do |x, y|
      expect(x).to be_between(0, PaceChart::WIDTH)
      expect(y).to be_between(0, PaceChart::HEIGHT)
    end
  end
end
