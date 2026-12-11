require "rails_helper"

RSpec.describe "SMART目標の今日の記録", type: :request do
  let!(:user) { User.create!(email: "rec@example.com", password: "password1", first_name: "a", last_name: "b") }

  before do
    post login_path, params: { email: user.email, password: "password1" }
    post habit_plans_path, params: { habit_plan: { title: "読書を習慣にする", behavior: "寝る前に本を読む" } }
  end

  let(:plan) { user.habit_plans.sole }
  let(:routine) { plan.custom_routine }

  def record(kind) = post(check_custom_routine_path(routine, kind: kind, back_to: "plan"))

  it "目標の画面に、2つの記録ボタンがある" do
    get habit_plan_path(plan)
    expect(response.body).to include("全部できた", "最小だけできた", "忙しい日は、これだけでOK")
  end

  it "全部できた記録を、そのときの段階と一緒に残す" do
    patch step_custom_routine_path(routine, direction: "next")
    record("full")
    expect(response).to redirect_to(habit_plan_path(plan))
    expect(routine.checks.sole).to have_attributes(kind: "full", level_number: 2, checked_on: Date.current)
  end

  it "最小だけの記録も「できた」になる" do
    record("minimum")
    expect(routine.checks.sole.kind).to eq "minimum"
    follow_redirect!
    expect(response.body).to include("Success!", "最小の行動ができました", "全部もできた", "今週 1回（全部 0 ・ 最小 1）")
    expect(response.body).not_to include("最小だけできた<")
  end

  it "同じ日に何度押しても1件。最小から全部へは書き換え、逆には下げない" do
    record("minimum")
    record("full")
    expect(routine.checks.sole.kind).to eq "full"
    record("minimum")
    expect(routine.checks.sole.kind).to eq "full"
  end

  it "知らない種類は、全部できたとして扱う" do
    record("bogus")
    expect(routine.checks.sole.kind).to eq "full"
  end

  it "取り消すと今日の分だけ消え、過去の記録は残る" do
    routine.check!(Date.current - 1, kind: "minimum")
    record("full")
    delete uncheck_custom_routine_path(routine, back_to: "plan")
    expect(response).to redirect_to(habit_plan_path(plan))
    expect(routine.checks.pluck(:checked_on)).to eq [ Date.current - 1 ]
  end

  it "段階を変えても、過去の記録の内容は変わらない" do
    record("minimum")
    patch step_custom_routine_path(routine, direction: "next")
    expect(routine.checks.sole).to have_attributes(kind: "minimum", level_number: 1)
  end

  it "日付は日本時間で分ける" do
    travel_to Time.utc(2026, 12, 14, 14, 59) do # 日本時間 12/14 23:59
      routine.check!
    end
    travel_to Time.utc(2026, 12, 14, 15, 1) do # 日本時間 12/15 0:01
      routine.check!
    end
    expect(routine.checks.order(:checked_on).pluck(:checked_on)).to eq [ Date.new(2026, 12, 14), Date.new(2026, 12, 15) ]
  end

  it "ルーティン一覧には「最小だけ」「取り消す」を置かず、アイコンから編集を開く" do
    get routines_path
    expect(response.body).not_to include("最小だけ")
    expect(response.body).to include(%(href="#{edit_custom_routine_path(routine)}"))

    post check_custom_routine_path(routine, kind: "minimum")
    follow_redirect!
    expect(response.body).to include("Success!")
    expect(response.body).not_to include("（最小）")
    expect(response.body).not_to include("取り消す")
  end

  it "右上の×は、確認してから削除する" do
    get routines_path
    form = Nokogiri::HTML(response.body).at_css(%(form[data-turbo-confirm][action="#{custom_routine_path(routine, in_place: 1)}"]))
    expect(form["data-turbo-confirm"]).to include("「#{routine.name}」を削除しますか？")
    expect(form.at_css('input[name="_method"]')["value"]).to eq "delete"
    # ブラウザ標準の確認窓が出ない環境があるので、アプリ内の確認窓を置く
    expect(Nokogiri::HTML(response.body).css("#confirm_dialog button").map { |b| b.text.strip }).to eq %w[キャンセル はい]

    expect { delete custom_routine_path(routine) }.to change(CustomRoutine, :count).by(-1)
    expect(response).to redirect_to(routines_path)
  end

  it "×で消すと、ページを移らずにその行だけが消える" do
    delete custom_routine_path(routine, in_place: 1), headers: { "Accept" => "text/vnd.turbo-stream.html, text/html" }
    expect(response).to have_http_status(:ok)
    expect(response.media_type).to eq "text/vnd.turbo-stream.html"
    expect(response.body).to include(%(action="remove" target="custom_routine_#{routine.id}"), %(target="routine_summary"), "0 / 3")
    expect(CustomRoutine.exists?(routine.id)).to be false
  end

  it "ホームに今日やることが出て、目標の画面を開ける。記録すると「Success!」" do
    get root_path
    expect(response.body).to include("読む本を、目につく所に置く", %(href="#{habit_plan_path(plan)}"))
    record("minimum")
    follow_redirect!
    get root_path
    expect(response.body).to include("読書を習慣にする ・ Success!")
  end

  it "他の人の目標には記録できない" do
    other = User.create!(email: "rec2@example.com", password: "password1", first_name: "c", last_name: "d")
    form = HabitPlanForm.new({ title: "他人の目標" })
    form.save(other)

    post check_custom_routine_path(form.plan.custom_routine, kind: "minimum")
    expect(response).to have_http_status(:not_found)
    expect(form.plan.custom_routine.checks).to be_empty
  end
end
