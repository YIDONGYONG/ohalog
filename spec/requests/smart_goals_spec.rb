require "rails_helper"

RSpec.describe "ペース目標", type: :request do
  let!(:user) { User.create!(email: "sg@example.com", password: "password1", first_name: "a", last_name: "b") }
  let(:params) { { title: "本を読む", start_value: "0", target_value: "20", unit: "冊", start_date: Date.current - 10, deadline: Date.current + 90 } }

  before { post login_path, params: { email: user.email, password: "password1" } }

  def goal = user.smart_goals.last

  it "作成して、点線の基準線と要約を表示する" do
    expect { post smart_goals_path, params: { smart_goal: params } }.to change(user.smart_goals, :count).by(1)
    follow_redirect!
    expect(response.body).to include("本を読む", "stroke-dasharray", "達成率", "1日の目安")
  end

  it "一覧と作成画面を開ける" do
    post smart_goals_path, params: { smart_goal: params }
    get smart_goals_path
    expect(response.body).to include("本を読む")
    get new_smart_goal_path
    expect(response).to have_http_status(:ok)
  end

  it "入れ違いの日付や、開始値と同じ目標値は保存しない" do
    expect { post smart_goals_path, params: { smart_goal: params.merge(deadline: Date.current - 20) } }.not_to change(SmartGoal, :count)
    expect(response.body).to include("開始日より後")
    expect { post smart_goals_path, params: { smart_goal: params.merge(target_value: "0") } }.not_to change(SmartGoal, :count)
    expect(response.body).to include("開始値と違う数")
  end

  describe "進み具合の入力" do
    before { post smart_goals_path, params: { smart_goal: params } }

    it "累計の保存・足し算・同じ日の上書きができる（1日1件）" do
      post smart_goal_progress_logs_path(goal), params: { value: "3", mode: "set" }
      post smart_goal_progress_logs_path(goal), params: { value: "1.5", mode: "add" }
      expect(goal.progress_logs.map { |l| l.value.to_f }).to eq [ 4.5 ]
      post smart_goal_progress_logs_path(goal), params: { value: "2", mode: "set" }
      expect(goal.progress_logs.reload.map { |l| l.value.to_f }).to eq [ 2.0 ]
    end

    it "数値でない入力、開始日前、未来の日付は保存しない" do
      [ { value: "abc" }, { value: "" }, { value: "Infinity" },
        { value: "1", recorded_at: (Date.current - 11).iso8601 }, { value: "1", recorded_at: (Date.current + 1).iso8601 } ].each do |bad|
        post smart_goal_progress_logs_path(goal), params: bad
        expect(response).to have_http_status(:unprocessable_entity), bad.inspect
      end
      expect(goal.progress_logs.count).to eq 0
    end

    it "記録を削除できる" do
      post smart_goal_progress_logs_path(goal), params: { value: "3" }
      delete smart_goal_progress_log_path(goal, goal.progress_logs.first)
      expect(goal.progress_logs.count).to eq 0
    end
  end

  it "他人の目標は見ることも記録することもできない" do
    other = User.create!(email: "sg2@example.com", password: "password1", first_name: "c", last_name: "d")
    theirs = other.smart_goals.create!(params)
    get smart_goal_path(theirs)
    expect(response).to have_http_status(:not_found)
    post smart_goal_progress_logs_path(theirs), params: { value: "1" }
    expect(response).to have_http_status(:not_found)
  end

  it "ゲストの掃除とアカウント削除で、目標と記録も消える" do
    post smart_goals_path, params: { smart_goal: params }
    goal.record_progress(1)
    user.update_columns(guest: true, created_at: 2.days.ago)
    GuestAccount.cleanup!
    expect([ SmartGoal.count, ProgressLog.count ]).to eq [ 0, 0 ]
  end
end
