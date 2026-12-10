require "rails_helper"

RSpec.describe TodaySummary do
  let(:user) { User.create!(email: "ts@example.com", password: "password1", first_name: "a", last_name: "b") }
  let!(:routines) { Routine.categories.keys.map { |c| user.routines.create!(category: c, current_level: 1) } }
  let(:summary) { described_class.new(user.reload) }

  it "何もしていなければ0%で、次は最初のルーティン" do
    expect(summary).to have_attributes(total: 4, done: 0, percent: 0, state: :start)
    expect(summary.next_item).to eq user.routines.order(:category).first
  end

  it "できた数に応じて進み、全部できたら100%" do
    routines.first(2).each(&:record_achieved!)
    expect(described_class.new(user)).to have_attributes(percent: 50, state: :going)
    routines[2].record_achieved!
    expect(described_class.new(user)).to have_attributes(percent: 75, state: :almost)
    routines[3].record_achieved!
    expect(described_class.new(user)).to have_attributes(percent: 100, state: :complete, next_item: nil)
  end

  it "休んだ分は達成に数えないが、残りがなければお休みの案内にする" do
    routines.first(3).each(&:record_achieved!)
    routines.last.record_missed!
    expect(described_class.new(user)).to have_attributes(done: 3, percent: 75, state: :rested)
  end

  it "今日が対象の自分のルーティンも数え、対象外の曜日は数えない" do
    today = user.custom_routines.create!(name: "水", icon: "water")
    user.custom_routines.create!(name: "別の曜日", icon: "leaf", weekdays: [ (Date.current.wday + 1) % 7 ])
    today.check!
    expect(summary).to have_attributes(total: 5, done: 1, percent: 20)
  end
end

RSpec.describe "ルーティン画面の全体の状況", type: :request do
  before { post guest_login_path }

  it "休んだ日の記録は Success! と表示しない" do
    routine = User.where(guest: true).last.routines.find_by!(category: :meditation)
    post miss_routine_path(routine)
    get routines_path
    expect(response.body).to include("今日はお休み")
    expect(response.body).not_to include("Success!")
  end

  it "一覧の上に表示し、記録すると差し替える" do
    get routines_path
    expect(response.body).to include('id="routine_summary"', "次の一歩へ")
    expect(response.body).not_to include("今日は休む")
    post activity_logs_path, params: { activity_log: { activity_key: "planning" } }, as: :turbo_stream
    expect(response.body).to include('target="routine_summary"', "25%")
  end
end
