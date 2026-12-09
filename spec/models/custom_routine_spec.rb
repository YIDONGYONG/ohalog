require "rails_helper"

RSpec.describe CustomRoutine do
  let(:user) { User.create!(email: "cr@example.com", password: "password1", first_name: "a", last_name: "b") }

  def build(**attrs) = user.custom_routines.build({ name: "水を飲む", icon: "water" }.merge(attrs))

  it "名前・アイコンが正しければ作れる" do
    expect(build).to be_valid
  end

  it "名前が空・長すぎる・アイコンが一覧にないと作れない" do
    expect(build(name: "")).not_to be_valid
    expect(build(name: "あ" * (CustomRoutine::NAME_MAX + 1))).not_to be_valid
    expect(build(icon: "unknown")).not_to be_valid
  end

  it "目安の時間は 1〜60 の整数（空でもよい）" do
    expect(build(minutes: nil)).to be_valid
    expect(build(minutes: 0)).not_to be_valid
    expect(build(minutes: CustomRoutine::MINUTES_RANGE.max + 1)).not_to be_valid
    expect(build(minutes: 1.5)).not_to be_valid
  end

  it "上限を超えて作れない" do
    CustomRoutine::MAX_PER_USER.times { |i| build(name: "r#{i}").save! }
    extra = build(name: "超過")
    expect(extra).not_to be_valid
    expect(extra.errors.full_messages.join).to include(CustomRoutine::MAX_PER_USER.to_s)
  end

  it "上限に達していても、既存のルーティンの編集はできる" do
    CustomRoutine::MAX_PER_USER.times { |i| build(name: "r#{i}").save! }
    existing = user.custom_routines.first
    expect(existing.update(name: "変更")).to be(true)
  end

  describe "チェック" do
    let(:routine) { build.tap(&:save!) }

    it "同じ日に2回チェックしても1件のまま" do
      2.times { routine.check! }
      expect(routine.checks.count).to eq(1)
      expect(routine).to be_checked_on
    end

    it "今日の分だけ取り消せる。別の日は残る" do
      routine.check!(Date.current - 1)
      routine.check!
      routine.uncheck!
      expect(routine).not_to be_checked_on
      expect(routine).to be_checked_on(Date.current - 1)
    end

    it "ルーティンを削除するとチェックも消える" do
      routine.check!
      expect { routine.destroy }.to change(CustomRoutineCheck, :count).by(-1)
    end
  end

  it "基本の4つの「全部できた日」には影響しない" do
    routine = build.tap(&:save!)
    routine.check!
    expect(user.clear_days(Date.current..Date.current)).to eq(0)
    expect(user.mornings_count).to eq(0)
  end
end

RSpec.describe CustomRoutine, "のやる曜日" do
  let(:user) { User.create!(email: "wd@example.com", password: "password1", first_name: "a", last_name: "b") }

  it "既定は毎日で、どの曜日でも active_on? が true" do
    routine = user.custom_routines.create!(name: "水", icon: "leaf")
    expect(routine.every_day?).to be true
    expect(routine.active_on?(Date.new(2026, 12, 9))).to be true
  end

  it "選んだ曜日だけ active_on? が true（0=日曜）" do
    routine = user.custom_routines.create!(name: "運動", icon: "walk", weekdays: %w[1 3])
    expect(routine.weekdays).to eq [ 1, 3 ]
    expect(routine.active_on?(Date.new(2026, 12, 7))).to be true  # 月曜
    expect(routine.active_on?(Date.new(2026, 12, 8))).to be false # 火曜
    expect(routine.every_day?).to be false
  end

  it "空欄や重複は取り除き、1つも選ばないと保存できない" do
    routine = user.custom_routines.create!(name: "読む", icon: "pen", weekdays: [ "", "5", "5" ])
    expect(routine.weekdays).to eq [ 5 ]
    expect(user.custom_routines.build(name: "x", icon: "leaf", weekdays: [ "" ])).not_to be_valid
  end

  it "範囲外の曜日は保存できない" do
    expect(user.custom_routines.build(name: "x", icon: "leaf", weekdays: [ 7 ])).not_to be_valid
  end
end

RSpec.describe CustomRoutine, "の並び順と時間帯" do
  let(:user) { User.create!(email: "ord@example.com", password: "password1", first_name: "a", last_name: "b") }
  let!(:first)  { user.custom_routines.create!(name: "A", icon: "leaf") }
  let!(:second) { user.custom_routines.create!(name: "B", icon: "leaf") }
  let!(:third)  { user.custom_routines.create!(name: "C", icon: "leaf") }

  it "並び順が重複していても、作った順に並ぶ" do
    expect(user.custom_routines.in_order.map(&:name)).to eq %w[A B C]
  end

  it "上へ・下へ動かせ、端では何も起きない" do
    third.move!(:up)
    expect(user.custom_routines.in_order.map(&:name)).to eq %w[A C B]
    first.move!(:up)
    expect(user.custom_routines.in_order.map(&:name)).to eq %w[A C B]
    first.move!(:down)
    expect(user.custom_routines.in_order.map(&:name)).to eq %w[C A B]
  end

  it "時間帯は既定が「いつでも」で、決められた値だけ受け付ける" do
    expect(first.time_of_day).to eq "anytime"
    first.time_of_day = "morning"
    expect(first).to be_valid
    first.time_of_day = "midnight"
    expect(first).not_to be_valid
  end
end
