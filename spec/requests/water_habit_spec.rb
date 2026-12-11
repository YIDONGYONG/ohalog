require "rails_helper"

RSpec.describe "水の習慣: コップとアラーム", type: :request do
  include ActiveSupport::Testing::TimeHelpers

  let!(:user) { User.create!(email: "water@example.com", password: "password1", first_name: "a", last_name: "b") }
  let(:turbo) { { "Accept" => "text/vnd.turbo-stream.html" } }

  before { post login_path, params: { email: user.email, password: "password1" } }

  def start(step: 4, **params)
    post goal_path, params: { habit: "lib_water", step: step, skip_deadline: "1", **params }
    user.custom_routines.find_by!(preset_key: "lib_water")
  end

  it "どの段階も、文言の杯数と目標の杯数がそろっている" do
    WaterCups::TARGETS.each do |key, targets|
      texts = I18n.t("custom_routines.preset_steps.#{key}")
      expect(texts.size).to eq(targets.size), key
      texts.zip(targets).each { |text, cups| expect(text).to include("#{cups}杯") }
    end
  end

  it "段階の杯数だけコップが出て、全部飲むと「できた」になる" do
    habit = start(step: 4)
    get root_path
    expect(response.body).to include("0 / 5杯")

    patch cups_custom_routine_path(habit, count: 4, back_to: "home"), headers: turbo
    expect(response.body).to include('target="today_habit"', "4 / 5杯")
    expect(habit.checked_on?).to be false

    patch cups_custom_routine_path(habit, count: 5, back_to: "home"), headers: turbo
    expect(response.body).to include("5 / 5杯", "All Clear!")
    expect(habit.checked_on?).to be true
  end

  it "1杯戻すと取り消し。多すぎる値は目標まで。取り消すと0に戻る" do
    habit = start(step: 2)
    patch cups_custom_routine_path(habit, count: 99)
    expect(habit.reload.cups_tracker.count).to eq 2
    patch cups_custom_routine_path(habit, count: 1)
    expect(habit.checked_on?).to be false
    patch cups_custom_routine_path(habit, count: 2)
    delete uncheck_custom_routine_path(habit)
    expect(habit.reload.cups_tracker.count).to eq 0
  end

  it "日が変わると0杯から" do
    habit = start
    patch cups_custom_routine_path(habit, count: 3)
    travel 1.day do
      expect(habit.reload.cups_tracker.count).to eq 0
    end
  end

  it "水ではない習慣と、他の人の習慣は変えられない" do
    other = user.custom_routines.create!(name: "本", icon: "pen")
    patch cups_custom_routine_path(other, count: 1)
    expect(response).to have_http_status(:not_found)
  end

  it "水の習慣の設定画面は、期限の代わりにアラーム設定" do
    get new_goal_path(habit: "lib_water")
    expect(response.body).to include("アラーム設定", "最初のアラーム", 'value="09:00"', "はじめる", "アラームなしで始める")
    expect(response.body).not_to include("目標期限", "deadline_on")
  end

  it "最初の時刻を決めると、杯数の回数だけ1時間ごとに鳴る。段階が上がれば回数も増える" do
    habit = start(step: 4, alarm_on: "1", alarm_first: "08:30")
    expect(habit.alarm_times).to eq [ 510 ]
    expect(habit.hourly_alarm_times).to eq [ 510, 570, 630, 690, 750 ]
    expect(habit.deadline_on).to be_nil

    habit.update!(step: 6)
    expect(habit.hourly_alarm_times.size).to eq 8
  end

  it "夜遅くに始めると、日付をまたぐ分は鳴らさない" do
    habit = start(step: 6, alarm_on: "1", alarm_first: "20:00")
    expect(habit.hourly_alarm_times).to eq [ 1200, 1260, 1320, 1380 ]
    get edit_custom_routine_path(habit)
    expect(response.body).to include("1時間ごとに4回（20:00〜23:00）")
  end

  it "「アラームなしで始める」と OFF では鳴らない" do
    expect(start(alarm_on: "1", alarm_first: "09:00", skip_alarm: "1").alarm_times).to eq []
    user.custom_routines.delete_all
    expect(start(alarm_first: "09:00").alarm_times).to eq []
  end

  it "編集で時刻を変えたり、消したりできる" do
    habit = start(alarm_on: "1", alarm_first: "08:00")
    get edit_custom_routine_path(habit)
    expect(response.body).to include('value="08:00"', "1時間ごとに5回（8:00〜12:00）")

    patch custom_routine_path(habit), params: { custom_routine: { name: habit.name }, alarm_on: "1", alarm_first: "10:00" }
    expect(habit.reload.alarm_times).to eq [ 600 ]
    patch custom_routine_path(habit), params: { custom_routine: { name: habit.name }, alarm_first: "10:00" }
    expect(habit.reload.alarm_times).to eq []
  end

  it "水ではない習慣には、アラームを出さない" do
    get new_goal_path(habit: "lib_sleep")
    expect(response.body).not_to include("アラーム")
  end

  describe WaterReminder do
    let(:sender) { instance_double(PushSender, deliver: true) }
    let!(:habit) { start(alarm_on: "1", alarm_first: "09:00") }

    before do
      allow(PushSender).to receive(:configured?).and_return(true)
      user.push_subscriptions.create!(endpoint: "https://push.example/w", p256dh: "p", auth: "a")
    end

    def run(time) = described_class.new(now: Time.zone.parse("#{Date.current} #{time}"), sender: sender).call

    it "時刻になったら1回だけ送る。1時間後にはまた送り、杯数の回数で終わる" do
      expect(run("08:50")).to eq 0
      expect(run("09:05")).to eq 1
      expect(run("09:15")).to eq 0
      expect(run("10:00")).to eq 1
      expect(run("13:00")).to eq 1 # 5杯なので、最後は13時
      expect(run("14:00")).to eq 0
    end

    it "飲んだ杯数に合わせて文を変える" do
      run("09:00")
      expect(sender).to have_received(:deliver).with(anything, hash_including(body: "水を飲みませんか？（0 / 5杯）"))
      habit.cups_tracker.set!(2)
      run("13:00")
      expect(sender).to have_received(:deliver).with(anything, hash_including(body: "あと3杯です（2 / 5杯）"))
    end

    it "全部飲んだ日は送らない" do
      habit.cups_tracker.set!(5)
      expect(run("09:00")).to eq 0
    end
  end
end
