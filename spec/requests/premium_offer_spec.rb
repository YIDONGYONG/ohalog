require "rails_helper"

RSpec.describe "はじめての習慣のあとの体験の案内", type: :request do
  include ActiveSupport::Testing::TimeHelpers

  let!(:user) { User.create!(email: "offer@example.com", password: "password1", first_name: "a") }

  before do
    allow(GooglePlayBilling).to receive(:configured?).and_return(true)
    post login_path, params: { email: user.email, password: "password1" }
  end

  def create_habit(key = "muscle_goal") = post(goal_path, params: { habit: key, skip_deadline: "1" })

  def offered? = response.body.include?("習慣がひとつ、できました")

  it "はじめての習慣を作ると、次の画面で一度だけ出る" do
    allow(Rails.configuration.x).to receive(:ad_slots).and_return(true)
    create_habit
    follow_redirect!
    expect(response.body).to include("習慣がひとつ、できました", "プレミアムなら、習慣を増やせて、広告も出ません。", "7日間無料で試す", "あとで", "その後は自動で有料になります")

    get root_path
    expect(offered?).to be false
  end

  it "閉じたら消えるように、並べ方は開いているときだけ指定している" do
    create_habit
    follow_redirect!
    classes = Nokogiri::HTML(response.body).at_css("dialog[aria-labelledby=premium-offer-title]")["class"].split
    expect(classes).to include("hidden", "open:grid")
    expect(classes).not_to include("grid", "flex", "block")
  end

  it "広告を出していない間は、「広告も出ません」と言わない" do
    allow(Rails.configuration.x).to receive(:ad_slots).and_return(false)
    create_habit
    follow_redirect!
    expect(response.body).to include("プレミアムなら、習慣を増やせます。")
    expect(response.body).not_to include("広告も出ません")
  end

  it "習慣がまだない人と、2つ目からは出ない" do
    get root_path
    expect(offered?).to be false
    user.custom_routines.create!(name: "本", icon: "pen")
    create_habit
    follow_redirect!
    expect(offered?).to be false
  end

  it "前に作った習慣では出ない" do
    user.custom_routines.create!(name: "本", icon: "pen")
    travel 1.day do
      post login_path, params: { email: user.email, password: "password1" }
      get root_path
      expect(offered?).to be false
    end
  end

  it "買えないとき（Google Play 未設定）と、プレミアムを使ったことがある人には出ない" do
    allow(GooglePlayBilling).to receive(:configured?).and_return(false)
    create_habit
    follow_redirect!
    expect(offered?).to be false

    allow(GooglePlayBilling).to receive(:configured?).and_return(true)
    user.update!(premium_until: 1.day.ago)
    get root_path
    expect(offered?).to be false
  end

  it "Turbo の先読みでは、見せたことにしない" do
    create_habit
    get routines_path, headers: { "X-Sec-Purpose" => "prefetch" }
    expect(user.reload.premium_offered_at).to be_nil
    get root_path
    expect(offered?).to be true
  end

  it "ゲストには出ない" do
    delete logout_path
    post guest_login_path
    guest = User.where(guest: true).last
    guest.custom_routines.delete_all
    guest.custom_routines.create!(name: "本", icon: "pen")
    get root_path
    expect(offered?).to be false
  end
end
