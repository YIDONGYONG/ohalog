require "rails_helper"

RSpec.describe "プレミアム", type: :request do
  let!(:user) { User.create!(email: "pre@example.com", password: "password1", first_name: "a", last_name: "b") }
  let(:billing) { instance_double(GooglePlayBilling, acknowledge: true) }
  let(:subscription) do
    GooglePlayBilling::Subscription.new(plan: "yearly", product_id: "premium_yearly", expires_at: 1.year.from_now, needs_acknowledgement: true)
  end

  before do
    post login_path, params: { email: user.email, password: "password1" }
    allow(GooglePlayBilling).to receive(:new).and_return(billing)
    allow(billing).to receive(:fetch).and_return(subscription)
  end

  def habit(number) = user.custom_routines.create(name: "習慣#{number}", icon: "leaf")

  it "月額600円と年額4,800円を案内する。受付の準備ができるまでは、買えない" do
    get premium_path
    expect(response.body).to include("600円/月", "4,800円/年", "月額より年2,400円お得", "購入の受付は準備中です")
    post premium_path, params: { purchase_token: "abc" }, as: :json
    expect(response).to have_http_status(:not_found)
    expect(user.reload).not_to be_premium
  end

  it "無料との違いを表で見せ、年額をおすすめする" do
    get premium_path
    expect(response.body).to include("無料とプレミアムの違い", "3つ", "30個", "3回まで", "毎月30回", "おすすめ", "1か月あたり400円")
    expect(response.body.index("年額プラン")).to be < response.body.index("月額プラン")
  end

  it "広告を出していない間は、比較の表に広告の行を出さない" do
    allow(Rails.configuration.x).to receive(:ad_slots).and_return(false)
    get premium_path
    expect(response.body).not_to include(">広告</th>")
  end

  it "ゲストには、アカウントを作る入り口を出す" do
    delete logout_path
    post guest_login_path
    get premium_path
    expect(response.body[/role="note".*?<\/div>/m]).to include(new_user_path)
  end

  it "無料は3つまで。プレミアムなら4つ目を作れる" do
    3.times { |i| habit(i) }
    expect(habit(3)).not_to be_persisted
    # 保存に失敗した習慣が関連に残っていると、ユーザーの更新と一緒に保存されるので読み直す
    user.reload.update!(premium_until: 1.month.from_now)
    expect(habit(4)).to be_persisted
    get routines_path
    expect(response.body[/id="custom_routines_count".*?<\/span>/m]).to include("4 / 30")
  end

  it "期限が切れても、作った習慣は消えない。新しくは増やせない" do
    user.update!(premium_until: 1.month.from_now)
    5.times { |i| habit(i) }
    user.update!(premium_until: 1.day.ago)
    expect(user.custom_routines.count).to eq 5
    expect(habit(9)).not_to be_persisted
  end

  it "上限まで使った無料の人にだけ、案内を出す" do
    get new_goal_path
    expect(response.body).not_to include("プレミアムへ")
    3.times { |i| habit(i) }
    get new_goal_path
    expect(response.body).to include("プレミアムへ")
  end

  context "受付の準備ができているとき" do
    before { allow(GooglePlayBilling).to receive(:configured?).and_return(true) }

    it "Google が本物と確かめた購入だけで、プレミアムになる" do
      post premium_path, params: { purchase_token: "token-1" }, as: :json
      expect(response).to have_http_status(:created)
      expect(user.reload).to be_premium
      expect(user.premium_plan).to eq "yearly"
      expect(billing).to have_received(:acknowledge)
    end

    it "確かめられない購入では、変わらない" do
      allow(billing).to receive(:fetch).and_return(nil)
      post premium_path, params: { purchase_token: "fake" }, as: :json
      expect(response).to have_http_status(:unprocessable_entity)
      expect(user.reload).not_to be_premium
    end

    it "ほかの人が使っている購入は、使えない" do
      User.create!(email: "other@example.com", password: "password1", first_name: "c", last_name: "d", play_purchase_token: "token-1")
      post premium_path, params: { purchase_token: "token-1" }, as: :json
      expect(response).to have_http_status(:conflict)
      expect(user.reload).not_to be_premium
    end

    it "期限が切れたら、更新されていないかを確かめる" do
      user.update!(premium_until: 1.day.ago, play_purchase_token: "token-1")
      get profile_path
      expect(user.reload).to be_premium
    end
  end

  it "ゲストは買えない" do
    allow(GooglePlayBilling).to receive(:configured?).and_return(true)
    delete logout_path
    post guest_login_path
    post premium_path, params: { purchase_token: "token-1" }, as: :json
    expect(response).to have_http_status(:forbidden)
  end
end
