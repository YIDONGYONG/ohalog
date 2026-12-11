require "rails_helper"

RSpec.describe "目標の8段階", type: :request do
  let!(:user) { User.create!(email: "lv@example.com", password: "password1", first_name: "a", last_name: "b") }

  before do
    post login_path, params: { email: user.email, password: "password1" }
    post habit_plans_path, params: { habit_plan: { title: "読書を習慣にする", behavior: "寝る前に本を読む" } }
  end

  let(:plan) { user.habit_plans.sole }
  let(:routine) { plan.custom_routine }

  def move(direction, from: routine.reload.step)
    patch step_custom_routine_path(routine, direction: direction, from: from, back_to: "plan")
  end

  it "目標を作ると8段階ができ、ステップ1と次の行動を表示する" do
    expect(routine.levels.map(&:level_number)).to eq (1..8).to_a
    get habit_plan_path(plan)
    expect(response.body).to include("いまの段階 ・ ステップ 1", "読む本を、目につく所に置く", "次は", "本を開く", "次の段階へ進む", "8段階の道のりを見る", "寝る前に本を読む")
  end

  it "実践した回数に関係なく、本人がボタンを押せば上がる。押さなければ上がらない" do
    20.times { |i| routine.check!(Date.current - i) }
    get routines_path
    expect(routine.reload.step).to eq 1

    routine.checks.delete_all
    move("next")
    expect(response).to redirect_to(habit_plan_path(plan))
    expect(routine.reload.step).to eq 2
  end

  it "8より上、1より下にはならない" do
    10.times { move("next") }
    expect(routine.reload.step).to eq 8
    get habit_plan_path(plan)
    expect(response.body).to include("目標の段階まで来ました")
    expect(response.body).not_to include("次の段階へ進む")
    10.times { move("back") }
    expect(routine.reload.step).to eq 1
  end

  it "段階を変えた履歴が残り、過去の記録は消えない" do
    routine.check!(Date.current - 1)
    move("next")
    move("back")
    expect(routine.level_changes.order(:id).pluck(:from_level, :to_level)).to eq [ [ 1, 2 ], [ 2, 1 ] ]
    expect(routine.checks.count).to eq 1
  end

  it "同じボタンが2回送られても、1段階だけ上がる" do
    2.times { move("next", from: 1) }
    expect(routine.reload.step).to eq 2
    expect(routine.level_changes.count).to eq 1
  end

  it "段階の内容を直せる。空にはできない" do
    patch habit_plan_level_path(plan, 1), params: { routine_level: { action_title: "表紙を見る" } }
    expect(response).to redirect_to(habit_plan_path(plan))
    expect(routine.levels.first.action_title).to eq "表紙を見る"

    patch habit_plan_level_path(plan, 1), params: { routine_level: { action_title: "" } }
    expect(response).to have_http_status(:unprocessable_entity)
  end

  it "目標を直しても、直した段階は上書きしない。作り直すと反映される" do
    patch habit_plan_level_path(plan, 1), params: { routine_level: { action_title: "表紙を見る" } }
    patch habit_plan_path(plan), params: { habit_plan: { title: "毎晩の運動", behavior: "10分走る" } }
    expect(routine.levels.reload.first.action_title).to eq "表紙を見る"

    move("next")
    routine.check!
    post habit_plan_levels_path(plan)
    expect(routine.levels.reload.last.action_title).to eq "10分走る"
    expect(routine.reload.step).to eq 2
    expect(routine.checks.count).to eq 1
  end

  it "段階がない前からの目標には、あとから作れる" do
    routine.levels.delete_all
    get habit_plan_path(plan)
    expect(response.body).to include("8段階をつくる")
    post habit_plan_levels_path(plan)
    expect(routine.levels.count).to eq 8
  end

  it "他の人の段階は見られない・直せない・動かせない" do
    other = User.create!(email: "lv2@example.com", password: "password1", first_name: "c", last_name: "d")
    form = HabitPlanForm.new({ title: "他人の目標" })
    form.save(other)
    theirs = form.plan

    get edit_habit_plan_level_path(theirs, 1)
    expect(response).to have_http_status(:not_found)
    patch habit_plan_level_path(theirs, 1), params: { routine_level: { action_title: "乗っ取り" } }
    expect(response).to have_http_status(:not_found)
    post habit_plan_levels_path(theirs)
    expect(response).to have_http_status(:not_found)
    patch step_custom_routine_path(theirs.custom_routine, direction: "next")
    expect(response).to have_http_status(:not_found)
    expect(theirs.custom_routine.reload.step).to eq 1
  end
end
