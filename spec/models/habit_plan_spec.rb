require "rails_helper"

RSpec.describe "SMARTの計画", type: :model do
  let(:user) { User.create!(email: "hp@example.com", password: "password1", first_name: "a", last_name: "b") }

  def form(attributes = {}) = HabitPlanForm.new({ title: "読書を続ける" }.merge(attributes))

  it "目標名だけで、習慣と計画を作れる" do
    expect(form.save(user)).to be true
    routine = user.custom_routines.sole
    expect(routine).to have_attributes(name: "読書を続ける", time_of_day: "anytime", weekdays: CustomRoutine::WEEKDAYS)
    expect(routine.habit_plan).to have_attributes(behavior: nil, starts_on: Date.current, review_on: Date.current + 30)
  end

  it "SMARTの答えを保存できる" do
    form(behavior: "本を読む", measure: "10ページ", minimum_action: "1文読む", daily_minutes: "15", reason: "学びたい", place: "机", time_of_day: "morning", weekdays: [ "1", "3" ]).save(user)
    expect(user.habit_plans.sole).to have_attributes(behavior: "本を読む", measure: "10ページ", minimum_action: "1文読む", daily_minutes: 15, reason: "学びたい", place: "机")
    expect(user.custom_routines.sole).to have_attributes(weekdays: [ 1, 3 ], time_of_day: "morning", minutes: 15)
  end

  it "目標名がない・長すぎるときは保存しない" do
    [ "", "あ" * 21 ].each { |title| expect(form(title: title).save(user)).to be false }
    expect(CustomRoutine.count).to eq 0
  end

  it "計画に不備があるときは、習慣も作らない" do
    invalid = form(review_on: Date.current - 1)
    expect(invalid.save(user)).to be false
    expect(invalid.errors.full_messages.join).to include("見直す日")
    expect(invalid).not_to be_persisted
    expect([ CustomRoutine.count, HabitPlan.count ]).to eq [ 0, 0 ]
  end

  it "編集に失敗しても、元の内容は変わらない" do
    form.save(user)
    plan = user.habit_plans.sole
    edit = HabitPlanForm.for(plan)
    edit.title = "新しい名前"
    edit.behavior = "あ" * 101
    expect(edit.save(user)).to be false
    expect(plan.custom_routine.reload.name).to eq "読書を続ける"
  end

  describe "8段階" do
    let(:routine) { user.custom_routines.create!(name: "読書", icon: "pen") }

    def levels(numbers = 1..8) = numbers.map { |n| { level_number: n, action_title: "段階#{n}", minimum_action: "1文読む" } }

    it "ちょうど8段階を、番号順に保存する" do
      RoutineLevel.replace_all!(routine, levels.to_a.reverse)
      expect(routine.levels.reload.map(&:level_number)).to eq (1..8).to_a
    end

    it "数が足りない・多い・番号が重複するときは保存しない" do
      [ levels(1..7), levels(1..9), levels([ 1, 2, 3, 4, 5, 6, 7, 7 ]) ].each do |bad|
        expect { RoutineLevel.replace_all!(routine, bad) }.to raise_error(ArgumentError)
      end
      expect(routine.levels.count).to eq 0
    end

    it "1つでも不備があれば、前の8段階を残す" do
      RoutineLevel.replace_all!(routine, levels)
      broken = levels
      broken[4][:minimum_action] = ""
      expect { RoutineLevel.replace_all!(routine, broken) }.to raise_error(ActiveRecord::RecordInvalid)
      expect(routine.levels.reload.size).to eq 8
    end

    it "DBでも、範囲外の番号と重複を止める" do
      RoutineLevel.replace_all!(routine, levels)
      row = { custom_routine_id: routine.id, action_title: "x", minimum_action: "x" }
      expect { RoutineLevel.transaction(requires_new: true) { RoutineLevel.insert_all!([ row.merge(level_number: 9) ]) } }.to raise_error(ActiveRecord::StatementInvalid)
      expect { RoutineLevel.transaction(requires_new: true) { RoutineLevel.insert_all!([ row.merge(level_number: 1) ]) } }.to raise_error(ActiveRecord::RecordNotUnique)
    end

    it "段階を入れ替えても、過去の記録は消えない" do
      routine.check!
      RoutineLevel.replace_all!(routine, levels)
      expect(routine.checks.sole.kind).to eq "full"
    end
  end

  it "記録の種類は full か minimum だけ" do
    routine = user.custom_routines.create!(name: "x", icon: "leaf")
    expect(routine.checks.build(checked_on: Date.current, kind: "minimum")).to be_valid
    expect(routine.checks.build(checked_on: Date.current, kind: "half")).not_to be_valid
  end

  it "古いゲストを掃除するとき、計画と段階も一緒に消せる" do
    guest = GuestAccount.create!
    HabitPlanForm.new({ title: "ゲストの目標" }).save(guest)
    routine = guest.custom_routines.sole
    RoutineLevel.replace_all!(routine, (1..8).map { |n| { level_number: n, action_title: "a", minimum_action: "b" } })
    routine.level_changes.create!(from_level: 1, to_level: 2, changed_on: Date.current)

    expect { GuestAccount.cleanup!(now: 2.days.from_now) }.not_to raise_error
    expect([ User.where(id: guest.id).count, HabitPlan.count, RoutineLevel.count, LevelChange.count ]).to eq [ 0, 0, 0, 0 ]
  end
end
