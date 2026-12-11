require "rails_helper"

RSpec.describe MorningReminder do
  let(:user) { User.create!(email: "wk@example.com", password: "password1", first_name: "a", last_name: "b", wake_minutes: 7 * 60) }
  let(:sender) { instance_double(PushSender, deliver: true) }
  let(:day) { Time.zone.local(2026, 12, 10) }

  before do
    allow(PushSender).to receive(:configured?).and_return(true)
    user.push_subscriptions.create!(endpoint: "https://push.example/1", p256dh: "k", auth: "a")
    user.routines.create!(category: :exercise, current_level: 1)
  end

  def run_at(hour, minute = 0) = described_class.new(now: day.change(hour: hour, min: minute), sender: sender).call

  it "起きる時間の時間帯に、1回目を送る（1日1回だけ）" do
    expect(run_at(7, 5)).to eq 1
    expect(sender).to have_received(:deliver).with(anything, hash_including(body: I18n.t("reminders.first")))
    expect(run_at(7, 10)).to eq 0
  end

  it "時間帯より前や、ずっと後には送らない" do
    expect(run_at(6, 59)).to eq 0
    expect(run_at(9, 0)).to eq 0
  end

  it "1時間後に何も記録がなければ、やさしい再通知を1回だけ送る" do
    run_at(7, 0)
    expect(run_at(8, 5)).to eq 1
    expect(sender).to have_received(:deliver).with(anything, hash_including(body: I18n.t("reminders.follow_up")))
    expect(run_at(8, 10)).to eq 0
  end

  it "今日すでに記録していたら、送らない" do
    user.routines.first.update!(last_recorded_on: day.to_date)
    expect(run_at(7, 5)).to eq 0
    expect(sender).not_to have_received(:deliver)
  end

  it "自分で追加した習慣を今日できていても、送らない" do
    habit = user.custom_routines.create!(name: "水を飲む", icon: "glass")
    habit.check!(day.to_date)
    expect(run_at(7, 5)).to eq 0
    expect(sender).not_to have_received(:deliver)
  end

  it "起きる時間が未設定の人・宛先のない人には送らない" do
    user.update!(wake_minutes: nil)
    expect(run_at(7, 5)).to eq 0
  end

  it "通知の鍵が未設定なら、何もしない" do
    allow(PushSender).to receive(:configured?).and_return(false)
    expect(run_at(7, 5)).to eq 0
  end

  it "送信に失敗したら、送った扱いにしない（次の呼び出しで再挑戦できる）" do
    allow(sender).to receive(:deliver).and_return(false)
    expect(run_at(7, 5)).to eq 0
    expect(user.reload.reminded_on).to be_nil
  end
end
