require "rails_helper"

RSpec.describe HabitReminder, "水ではない習慣" do
  let(:user) { User.create!(email: "remind@example.com", password: "password1", first_name: "a") }
  let(:sender) { instance_double(PushSender, deliver: true) }
  let!(:habit) { user.custom_routines.create!(name: "体にいい食事", icon: "meal", preset_key: "lib_meal", alarm_times: [ 720 ]) }

  before do
    allow(PushSender).to receive(:configured?).and_return(true)
    user.push_subscriptions.create!(endpoint: "https://push.example/m", p256dh: "p", auth: "a")
  end

  def run(time) = described_class.new(now: Time.zone.parse("#{Date.current} #{time}"), sender: sender).call

  it "時刻になったら、今日やることを1回だけ知らせる" do
    expect(run("11:50")).to eq 0
    expect(run("12:05")).to eq 1
    expect(run("12:15")).to eq 0
    expect(run("13:05")).to eq 0
    expect(sender).to have_received(:deliver).with(anything, hash_including(title: "体にいい食事", body: "野菜をひと口食べる")).once
  end

  it "できた日と、しまった習慣は知らせない" do
    habit.check!
    expect(run("12:00")).to eq 0
    habit.checks.delete_all
    habit.update_columns(archived_at: Time.current)
    expect(run("12:00")).to eq 0
  end

  it "自分で作った習慣は、名前を知らせる" do
    habit.destroy
    user.custom_routines.create!(name: "植物に水", icon: "leaf", alarm_times: [ 720 ])
    run("12:00")
    expect(sender).to have_received(:deliver).with(anything, hash_including(body: "植物に水"))
  end
end
