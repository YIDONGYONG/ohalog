require "rails_helper"

RSpec.describe "質問3つの目標設定", type: :request do
  let!(:user) { User.create!(email: "tiny@example.com", password: "password1", first_name: "a", last_name: "b") }
  let(:answers) { { tiny_goal: { habit: "exercise", step: "スクワットを1回する", cue: "wake" } } }

  before { post login_path, params: { email: user.email, password: "password1" } }

  it "目標の作成画面から開き、3つの質問を表示する" do
    get new_habit_plan_path
    expect(response.body).to include('href="/tiny_goal/new"')
    get new_tiny_goal_path
    expect(response.body).to include("どんな習慣をつくりたいですか？", "いちばん小さな一歩は？", "いつやりますか？", "くわしい目標を書く")
  end

  it "答えると自分のルーティンができ、ホームにきっかけと一緒に出る" do
    post tiny_goal_path, params: answers
    expect(response).to redirect_to(root_path)
    expect(flash[:notice]).to include("起きたらすぐ、スクワットを1回する")
    expect(user.custom_routines.last).to have_attributes(name: "スクワットを1回する", cue: "wake", icon: "walk", time_of_day: "morning")
    get root_path
    expect(response.body).to include("起きたらすぐ", "スクワットを1回する")
    get routines_path
    expect(response.body).to include("スクワットを1回する")
  end

  it "一歩が空や長すぎるときは、日本語で知らせて作らない" do
    [ "", "あ" * 21 ].each do |step|
      post tiny_goal_path, params: { tiny_goal: answers[:tiny_goal].merge(step: step) }
      expect(response).to have_http_status(:unprocessable_entity)
      expect(response.body).to include("小さな一歩")
    end
    expect(CustomRoutine.count).to eq 0
  end

  it "水は一歩を書かなくても、1日3杯の段階から始まり、2Lまで進める" do
    post tiny_goal_path, params: { tiny_goal: { habit: "water", step: "", cue: "wake" } }
    expect(response).to redirect_to(root_path)
    routine = user.custom_routines.last
    expect(routine).to have_attributes(name: "水を飲む", preset_key: "water", step: 1)
    expect(routine.todays_text).to eq "水を1日3杯飲む（750ml）"
    expect(routine.steps.texts.last).to include("2L")
    get root_path
    expect(response.body).to include("水を1日3杯飲む（750ml）")
  end

  it "知らないきっかけは受け付けない" do
    post tiny_goal_path, params: { tiny_goal: answers[:tiny_goal].merge(cue: "xxx") }
    expect(response).to have_http_status(:unprocessable_entity)
    expect(CustomRoutine.count).to eq 0
  end

  it "上限まで作っていたら、入力の前に知らせる" do
    CustomRoutine::MAX_PER_USER.times { |i| user.custom_routines.create!(name: "習慣#{i}", icon: "leaf") }
    get new_tiny_goal_path
    expect(response).to redirect_to(new_goal_path)
  end
end
