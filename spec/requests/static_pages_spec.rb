require 'rails_helper'

RSpec.describe "StaticPages", type: :request do
  it "shows the landing page when logged out" do
    get root_path
    expect(response).to have_http_status(:ok)
    expect(response.body).to include("また始めても").and include("はじめる")
  end

  context "when logged in" do
    let!(:user) { User.create!(email: "home@example.com", password: "password1", first_name: "a", last_name: "b") }

    before { post login_path, params: { email: user.email, password: "password1" } }

    it "まだ何もない人には、習慣を選ぶボタンだけを見せる" do
      get root_path
      expect(response.body).to include("小さな目標を", "設定しましょう", "目標設定する")
      expect(response.body).not_to include("レベル1からスタート", 'id="today_habit"')
    end

    it "shows a single step with one start button, then the finished state" do
      post routines_path
      get root_path
      expect(response.body).to include("goal-card").and include("玄関の前に10秒立つ")

      expect(response.body.scan('class="goal-card"').size).to eq 2

      user.routines.find_by(category: :meditation).record_missed!
      get root_path
      expect(response.body.scan('class="goal-card"').size).to eq 2
      expect(response.body).to include("今日はお休み")

      user.routines.reject(&:meditation?).each { |r| r.record_achieved! }
      get root_path
      expect(response.body).to include("今日の一歩、できました")
      expect(response.body.scan('class="goal-card"').size).to eq 1 # 瞑想だけ残る
    end
  end
end

RSpec.describe "Health check", type: :request do
  it "responds 200 without login" do
    get "/up"
    expect(response).to have_http_status(:ok)
  end
end

RSpec.describe "ホームの内容", type: :request do
  it "写真の目標カードを出し、集計や庭のカードは出さない" do
    post guest_login_path
    get root_path
    expect(response.body).to include("top_goal", "小さな目標を", "設定しましょう", "目標設定する", 'href="/goal/new"')
    expect(response.body).not_to include("最優先の目標")
    expect(response.body).not_to include("朝の庭", "今日までの歩み", "これまでに迎えた朝", "小さな証拠")
  end
end

RSpec.describe "はじめての方への案内", type: :request do
  it "ルーティンを始める前だけ表示し、始めたら消える" do
    user = User.create!(email: "welcome@example.com", password: "password1", first_name: "a", last_name: "b")
    post login_path, params: { email: user.email, password: "password1" }
    get root_path
    expect(response.body).to include("はじめての方へ").and include("休んでも大丈夫")

    post routines_path
    get root_path
    expect(response.body).not_to include("はじめての方へ")
  end
end
