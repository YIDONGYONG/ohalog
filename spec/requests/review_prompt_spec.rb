require "rails_helper"

RSpec.describe "3日続いた日の評価のお願い", type: :request do
  let!(:user) { User.create!(email: "review@example.com", password: "password1", first_name: "a") }
  let(:habit) { user.custom_routines.create!(name: "本", icon: "pen") }

  before do
    allow(ReviewPrompt).to receive(:store_url).and_return("https://play.google.com/store/apps/details?id=com.example.app")
    post login_path, params: { email: user.email, password: "password1" }
  end

  def done(*days_ago) = days_ago.each { |n| habit.check!(Date.current - n) }

  def asked? = response.body.include?("応援の評価をお願いします")

  it "3日続いた日に、一度だけ出る" do
    done(0, 1, 2)
    get root_path
    expect(response.body).to include("3日続きました！", "評価する", "あとで", "com.example.app")

    get root_path
    expect(asked?).to be false
  end

  it "2日だけ、飛び飛び、今日まだのときは出ない" do
    [ [ 0, 1 ], [ 0, 2, 3 ], [ 1, 2, 3 ] ].each do |days|
      habit.checks.delete_all
      done(*days)
      get root_path
      expect(asked?).to be(false), days.inspect
    end
  end

  it "ストアのアドレスがなければ出ない" do
    allow(ReviewPrompt).to receive(:store_url).and_return(nil)
    done(0, 1, 2)
    get root_path
    expect(asked?).to be false
    expect(user.reload.review_asked_at).to be_nil
  end
end
