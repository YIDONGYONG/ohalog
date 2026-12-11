require "rails_helper"

RSpec.describe GuestAccount do
  # 曜日によって日付の並びが変わるので、1週間のすべての曜日で確かめる
  (Date.new(2026, 12, 7)..Date.new(2026, 12, 13)).each do |date|
    context "on #{date.strftime('%A')}" do
      around { |example| travel_to(date.in_time_zone.change(hour: 9)) { example.run } }

      let!(:user) { described_class.create! }

      it "creates a guest with four routines and nothing recorded today" do
        expect(user).to be_guest
        expect(user.routines.count).to eq(4)
        expect(user.routines.none?(&:recorded_today?)).to be(true)
        expect(user.routine_logs.where(recorded_on: Date.current)).to be_empty
      end

      it "shows the promotion notice and does not re-judge last week" do
        expect(user.weekly_reviews.pending.map(&:outcome)).to eq([ "promoted" ])
        expect(WeeklyEvaluator.new(user).call).to be_nil
      end

      it "has sample records consistent with the reviews" do
        monday = Date.current.beginning_of_week
        expect(user.clear_days((monday - 14)..(monday - 8))).to be >= WeeklyReview::PROMOTE_CLEAR_DAYS
        expect(user.clear_days((monday - 7)..(monday - 1))).to eq(4)
      end

      it "does not look like the guest has been away" do
        expect(HomePresenter.new(user)).not_to be_returning
      end

      it "fills the two-week garden with past mornings" do
        garden = HomePresenter.new(user).garden
        expect(garden.last.date).to eq(Date.current)
        expect(garden.count { |cell| cell.state == :grown }).to be >= 6
      end
    end
  end

  describe ".cleanup!" do
    it "removes only guests older than the TTL, with their records" do
      old_guest = described_class.create!(now: Time.current)
      old_guest.update_columns(created_at: 2.days.ago)
      new_guest = described_class.create!
      ActivityLog.create!(user: old_guest, level: 1, activity_key: "planning", kind: :check,
                          started_at: Time.current, completed_at: Time.current)
      member = User.create!(email: "m@example.com", password: "password1", first_name: "a", last_name: "b",
                            created_at: 1.year.ago)

      described_class.cleanup!

      expect(User.all).to contain_exactly(new_guest, member)
      [ Routine, ActivityLog, WeeklyReview, Vision ].each do |model|
        expect(model.where(user_id: old_guest.id)).to be_empty
      end
      expect(RoutineLog.count).to eq(new_guest.routine_logs.count)
    end

    it "自分のルーティン・コーチの一言・通知の宛先があるゲストも掃除できる" do
      guest = described_class.create!
      routine = guest.custom_routines.create!(name: "水を飲む", icon: "water")
      routine.check!
      guest.coach_messages.create!(for_date: Date.current, body: "おはようございます", source: "fallback")
      guest.push_subscriptions.create!(endpoint: "https://push.example/g", p256dh: "k", auth: "a")
      guest.update_columns(created_at: 2.days.ago)

      expect { described_class.cleanup! }.to change(User, :count).by(-1)
      expect([ CustomRoutine.count, CustomRoutineCheck.count, CoachMessage.count, PushSubscription.count ]).to all(eq(0))
    end
  end
end
