require "rails_helper"

RSpec.describe "先週のふりかえり", type: :request do
  let!(:user) { User.create!(email: "wi@example.com", password: "password1", first_name: "山田", last_name: "太郎") }
  let(:client) { instance_double(AnthropicClient, configured?: true, complete: "先週は水を飲めましたね。") }
  let(:habit) { user.custom_routines.create!(name: "水を飲む", icon: "glass") }
  let(:last_monday) { Date.current.beginning_of_week - 7 }

  before do
    allow(AnthropicClient).to receive(:new).and_return(client)
    post login_path, params: { email: user.email, password: "password1" }
  end

  it "無料の人には案内だけを出し、AIを呼ばない" do
    habit.check!(last_monday)
    get weekly_insight_path
    expect(response.body).to include("プレミアムを見る")
    expect(client).not_to have_received(:complete)
  end

  context "プレミアム" do
    before { user.update!(premium_until: 1.month.from_now) }

    it "先週の記録からAIが書き、同じ週は使い回す" do
      habit.check!(last_monday)
      2.times { get weekly_insight_path }
      expect(response.body).to include("先週は水を飲めましたね。")
      expect(client).to have_received(:complete).once
    end

    it "言語を切り替えたら、その言語で書き直し、元の言語の分も残す" do
      habit.check!(last_monday)
      allow(client).to receive(:complete).and_return("日本語のふりかえり", "An English review")
      get weekly_insight_path
      patch locale_path(locale: "en")
      get weekly_insight_path
      expect(response.body).to include("An English review")
      patch locale_path(locale: "ja")
      get weekly_insight_path
      expect(response.body).to include("日本語のふりかえり")
      expect(client).to have_received(:complete).twice
    end

    it "AIに、名前やメールを送らない" do
      habit.check!(last_monday)
      get weekly_insight_path
      expect(client).to have_received(:complete) do |user:, **|
        expect(user).to include("水を飲む")
        expect(user).not_to include("山田", "wi@example.com")
      end
    end

    it "AIが失敗したら、記録をもとにした定型文にする" do
      allow(client).to receive(:complete).and_return(nil)
      habit.check!(last_monday)
      get weekly_insight_path
      expect(response.body).to include("先週は1日", "「水を飲む」は1日できています")
    end

    it "先週の記録がなければ、AIを呼ばない" do
      habit.check!(Date.current)
      get weekly_insight_path
      expect(response.body).to include("先週の記録がまだありません")
      expect(client).not_to have_received(:complete)
    end
  end

  it "月間レポートは、今月を開いたときだけ読み込む" do
    get monthly_report_path
    expect(response.body).to include(weekly_insight_path)
    get monthly_report_path(month: Date.current.prev_month.strftime("%Y-%m"))
    expect(response.body).not_to include(weekly_insight_path)
  end
end
