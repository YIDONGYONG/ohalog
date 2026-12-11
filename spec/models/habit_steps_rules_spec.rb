require "rails_helper"

RSpec.describe HabitSteps, "7日で見るルール" do
  let(:today) { Date.new(2026, 12, 20) }
  let(:user) { User.create!(email: "steps@example.com", password: "password1", first_name: "a") }
  let(:habit) do
    user.custom_routines.create!(name: "水", icon: "water", preset_key: "lib_water", step: 3, step_started_on: today - 30)
  end

  def done(*days_ago, kind: "full")
    days_ago.each { |n| habit.checks.create!(checked_on: today - n, kind: kind, level_number: 3) }
  end

  it "7日のうち5日できたら、次の一歩を勧める" do
    done(0, 1, 2, 4)
    expect(habit.steps.checks_count(today)).to eq(4)
    done(6)
    expect(habit.steps.checks_count(today)).to eq(5)
  end

  it "7日より前の記録は数えない" do
    done(7, 8, 9, 10, 11)
    expect(habit.steps.checks_count(today)).to eq(0)
  end

  it "直近の7日で2日以下なら、軽くすることを勧める" do
    done(1, 5)
    expect(habit.steps.struggling?(today)).to be true
  end

  it "3日できていれば勧めない。「最小だけ」の日も、できた日に数える" do
    done(1, 3)
    done(5, kind: "minimum")
    expect(habit.steps.struggling?(today)).to be false
  end

  it "始めたばかりの段階では勧めない" do
    habit.update!(step_started_on: today - 3)
    expect(habit.steps.struggling?(today)).to be false
  end

  it "いちばん下の段階と、今日できた日には勧めない" do
    done(0)
    expect(habit.steps.struggling?(today)).to be false
    habit.checks.delete_all
    habit.update!(step: 1)
    expect(habit.steps.struggling?(today)).to be false
  end

  it "休みの曜日は数えない（週3回の習慣は、直近7回で見る）" do
    habit.update!(weekdays: [ 1, 3, 5 ])
    active = (1..30).map { |n| today - n }.select { |date| habit.active_on?(date) }
    active.first(3).each { |date| habit.checks.create!(checked_on: date, kind: "full", level_number: 3) }
    expect(habit.steps.struggling?(today)).to be false
    expect(habit.steps.checks_count(today)).to eq(3)
  end
end

RSpec.describe "軽くする提案の画面", type: :request do
  it "できない日が続くと出て、押すと一段階下がる" do
    user = User.create!(email: "easy@example.com", password: "password1", first_name: "a")
    habit = user.custom_routines.create!(name: "水", icon: "water", preset_key: "lib_water", step: 3, step_started_on: Date.current - 30)
    post login_path, params: { email: user.email, password: "password1" }

    get routines_path
    expect(response.body).to include("今週は、一段階軽くしてみませんか？", "一段階軽くする")

    patch step_custom_routine_path(habit, direction: "back", from: 3)
    expect(habit.reload.step).to eq(2)
    get routines_path
    expect(response.body).not_to include("今週は、一段階軽くしてみませんか？")
  end
end
