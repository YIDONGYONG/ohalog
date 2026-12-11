require "rails_helper"

RSpec.describe PersonalStats do
  let(:user) { User.create!(email: "ps@example.com", password: "password1", first_name: "a", last_name: "b") }
  let(:routine) { user.routines.create!(category: :exercise, current_level: 1) }
  let(:today) { Date.new(2026, 12, 10) }

  def achieve(*dates) = dates.each { |date| routine.logs.create!(recorded_on: date, achieved: true) }
  def stats(period = nil) = described_class.new(user, period: period, today: today)

  it "記録がなければ、すべて0" do
    expect(stats).to have_attributes(total_minutes: 0, active_days: 0, current_streak: 0, longest_streak: 0, points: 0, period: 30)
  end

  it "活動日数は期間の中だけ数える。知らない期間は30日にする" do
    achieve(today, today - 6, today - 7, today - 29, today - 30)
    expect(stats(7).active_days).to eq 2
    expect(stats(30).active_days).to eq 4
    expect(stats(999).period).to eq 30
  end

  it "現在の連続は、今日がまだでも昨日まで続いていれば残る" do
    achieve(today - 1, today - 2, today - 3)
    expect(stats.current_streak).to eq 3
    achieve(today)
    expect(stats.current_streak).to eq 4
  end

  it "2日あくと現在の連続は0。最長は残る" do
    achieve(*(1..5).map { |n| today - 10 - n })
    expect(stats).to have_attributes(current_streak: 0, longest_streak: 5)
  end

  it "合計分数は、期間内のタイマーの秒数を分にする" do
    now = today.in_time_zone + 7.hours
    user.activity_logs.insert_all!([ { level: 1, activity_key: "exercise", kind: 0, actual_seconds: 190, target_seconds: 190, started_at: now, completed_at: now } ])
    expect(stats.total_minutes).to eq 3
  end

  it "ポイントは今月の達成1回で2、上限は100。自分のルーティンも数える" do
    achieve(today, today - 1, today - 40)
    custom = user.custom_routines.create!(name: "水", icon: "water")
    custom.check!(today - 3)
    expect(stats.points).to eq 6
    expect(stats.active_days).to eq 3
  end
end

RSpec.describe "プロフィールの個人統計とカレンダー", type: :request do
  before { post guest_login_path }

  it "プロフィールには統計を、ホームにはカレンダーを表示する" do
    get profile_path
    expect(response.body).to include("個人統計", "合計分数", "現在の連続記録", "最長連続記録")
    expect(response.body).not_to include('id="activity_calendar"')
    get root_path
    expect(response.body).to include('id="activity_calendar"')
  end

  it "期間と月を切り替えられる。未来や不正な月は今月にする" do
    get profile_path(days: 7)
    expect(response.body).to include("過去7日間")
    get root_path(month: "2026-01")
    expect(response.body).to include("1月, 2026")
    [ "2999-01", "abc" ].each do |bad|
      get root_path(month: bad)
      expect(response.body).to include("#{Date.current.month}月, #{Date.current.year}")
    end
  end
end
