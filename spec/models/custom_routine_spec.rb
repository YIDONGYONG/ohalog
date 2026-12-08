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
