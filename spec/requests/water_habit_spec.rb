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

  it "目標設定でアラームの時刻を決め、編集で消せる" do
    get new_goal_path(habit: "lib_water")
    expect(response.body).to include("アラーム", 'value="09:00"', 'value="13:00"', 'value="18:00"')

    habit = start(alarm_on: "1", alarm_times: [ "18:30", "08:00", "" ])
    expect(habit.alarm_times).to eq [ 480, 1110 ]

    get edit_custom_routine_path(habit)
    expect(response.body).to include('value="08:00"')
    patch custom_routine_path(habit), params: { custom_routine: { name: habit.name }, alarm_times: [ "08:00" ] }
    expect(habit.reload.alarm_times).to eq []
  end

  it "水ではない習慣には、アラームを出さない" do
    get new_goal_path(habit: "lib_sleep")
    expect(response.body).not_to include("アラーム")
  end

  describe WaterReminder do
    let(:sender) { instance_double(PushSender, deliver: true) }
    let!(:habit) { start(alarm_on: "1", alarm_times: [ "09:00", "13:00" ]) }

    before do
      allow(PushSender).to receive(:configured?).and_return(true)
      user.push_subscriptions.create!(endpoint: "https://push.example/w", p256dh: "p", auth: "a")
    end

    def run(time) = described_class.new(now: Time.zone.parse("#{Date.current} #{time}"), sender: sender).call

    it "時刻になったら1回だけ送る。次の時刻にはまた送る" do
      expect(run("08:50")).to eq 0
      expect(run("09:05")).to eq 1
      expect(run("09:15")).to eq 0
      expect(run("13:00")).to eq 1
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
