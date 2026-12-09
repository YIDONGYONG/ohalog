require "rails_helper"

RSpec.describe MorningCoach do
  let(:user) { User.create!(email: "ai@example.com", password: "password1", first_name: "山田", last_name: "太郎") }
  let(:client) { instance_double(AnthropicClient, configured?: true, complete: "今日もゆっくり、小さな一歩から。") }
  let(:today) { Date.new(2026, 12, 10) }
  let(:coach) { described_class.new(client: client, today: today) }

  def log!(date, achieved: true)
    routine = user.routines.find_or_create_by!(category: :exercise) { |r| r.current_level = 1 }
    routine.logs.create!(recorded_on: date, achieved: achieved, completed_fully: achieved)
  end

  it "AIの文章を保存して返し、同じ日は使い回す（AIは1回だけ呼ぶ）" do
    first = coach.message_for(user)
    expect(first).to have_attributes(body: "今日もゆっくり、小さな一歩から。", source: "ai")
    coach.message_for(user)
    expect(client).to have_received(:complete).once
  end

  it "AIに送る内容に、名前・メール・自由な文章を含めない" do
    log!(today - 1)
    coach.message_for(user)
    expect(client).to have_received(:complete) do |system:, user: |
      expect(user).not_to include("山田", "ai@example.com")
      expect(JSON.parse(user).keys).to contain_exactly("situation", "level", "max_level", "mornings_total", "achieved_days_last_7", "rest_days_last_7")
      expect(system).to include("責めない")
    end
  end

  it "AIが失敗（nil）したら、状況に合った定型文にする" do
    allow(client).to receive(:complete).and_return(nil)
    message = coach.message_for(user)
    expect(message.source).to eq "fallback"
    expect(I18n.t("coach.fallback.new")).to include(message.body)
  end

  it "鍵が未設定でも、定型文で動く" do
    allow(client).to receive(:configured?).and_return(false)
    expect(coach.message_for(user).source).to eq "fallback"
    expect(client).not_to have_received(:complete)
  end

  it "ゲストにはAIを使わない" do
    user.update!(guest: true)
    expect(coach.message_for(user).source).to eq "fallback"
    expect(client).not_to have_received(:complete)
  end

  it "全体の1日の上限に達したら、AIを使わない" do
    stub_const("MorningCoach::DAILY_AI_LIMIT", 0)
    expect(coach.message_for(user).source).to eq "fallback"
  end

  it "長すぎる返答は使わず、定型文にする" do
    allow(client).to receive(:complete).and_return("あ" * (MorningCoach::MAX_CHARS * 2 + 1))
    expect(coach.message_for(user).source).to eq "fallback"
  end

  describe "状況の分類" do
    def situation = coach.send(:situation_for, user)

    it "記録がなければ :new" do
      expect(situation).to eq :new
    end

    it "しばらく記録がなければ :returning" do
      log!(today - 10)
      expect(situation).to eq :returning
    end

    it "直近7日に5日以上達成していれば :steady、そうでなければ :building" do
      log!(today - 1)
      expect(situation).to eq :building
      (2..5).each { |n| log!(today - n) }
      expect(situation).to eq :steady
    end
  end
end
