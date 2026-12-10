require "rails_helper"

RSpec.describe "SMARTの目標設定", type: :request do
  let!(:user) { User.create!(email: "hpr@example.com", password: "password1", first_name: "a", last_name: "b") }

  before { post login_path, params: { email: user.email, password: "password1" } }

  def create_plan(attributes = {})
    post habit_plans_path, params: { habit_plan: { title: "読書を習慣にする" }.merge(attributes) }
  end

  it "ホームの「目標設定する」から開き、SMARTの質問を表示する" do
    get root_path
    expect(response.body).to include('href="/habit_plans/new"')
    get new_habit_plan_path
    expect(response.body).to include("どんな目標ですか？", "具体的に、何をしますか？", "どうなったら「できた」ですか？", "いちばん忙しい日でもできることは？", "どうして、この習慣が大切ですか？", "いつから始めますか？")
  end

  it "目標だけで作れて、内容の画面に移る" do
    expect { create_plan }.to change(HabitPlan, :count).by(1)
    expect(response).to redirect_to(habit_plan_path(HabitPlan.last))
    follow_redirect!
    expect(response.body).to include("読書を習慣にする", "今日の記録をする")
  end

  it "答えた内容を表示し、ルーティン画面にも出る" do
    create_plan(behavior: "寝る前に本を読む", measure: "10ページ", minimum_action: "1文だけ読む", daily_minutes: "15", reason: "楽しいから", place: "寝室", time_of_day: "evening", weekdays: [ "", "1", "3" ])
    get habit_plan_path(HabitPlan.last)
    expect(response.body).to include("寝る前に本を読む", "10ページ", "1文だけ読む", "15分", "楽しいから", "寝室", "月・水", "夜")
    get routines_path
    expect(response.body).to include("読書を習慣にする", "読む本を、目につく所に置く", "ステップ 1", "目標を見る")
  end

  it "あとから直せる" do
    create_plan
    plan = HabitPlan.last
    get edit_habit_plan_path(plan)
    expect(response.body).to include('value="読書を習慣にする"')
    patch habit_plan_path(plan), params: { habit_plan: { title: "毎晩の読書", behavior: "本を開く" } }
    expect(response).to redirect_to(habit_plan_path(plan))
    expect(plan.reload.behavior).to eq "本を開く"
    expect(plan.custom_routine.name).to eq "毎晩の読書"
  end

  it "不備があるときは、日本語で知らせて作らない" do
    create_plan(title: "")
    expect(response).to have_http_status(:unprocessable_entity)
    expect(response.body).to match(/目標 ?を入力してください/)
    create_plan(starts_on: Date.current.to_s, review_on: (Date.current - 1).to_s)
    expect(response.body).to match(/見直す日 ?は始める日より後にしてください/)
    expect(HabitPlan.count).to eq 0
  end

  it "他の人の目標は見られない・直せない" do
    other = User.create!(email: "hpo@example.com", password: "password1", first_name: "c", last_name: "d")
    form = HabitPlanForm.new({ title: "他人の目標" })
    form.save(other)

    get habit_plan_path(form.plan)
    expect(response).to have_http_status(:not_found)
    get edit_habit_plan_path(form.plan)
    expect(response).to have_http_status(:not_found)
    patch habit_plan_path(form.plan), params: { habit_plan: { title: "乗っ取り" } }
    expect(response).to have_http_status(:not_found)
    expect(form.plan.custom_routine.reload.name).to eq "他人の目標"
  end

  it "上限まで作っていたら、質問の前に知らせる" do
    CustomRoutine::MAX_PER_USER.times { |i| user.custom_routines.create!(name: "習慣#{i}", icon: "leaf") }
    get new_habit_plan_path
    expect(response).to redirect_to(routines_path)
  end

  it "ルーティンを削除すると、計画も消える" do
    create_plan
    expect { delete custom_routine_path(HabitPlan.last.custom_routine) }.to change(HabitPlan, :count).by(-1)
  end
end
