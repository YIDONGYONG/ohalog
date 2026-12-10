require "rails_helper"

# 同時に作成しても、上限を超えないこと。本物の並行実行にするため、このファイルはトランザクションを使わず自分で片付ける
RSpec.describe CustomRoutine, "の上限（同時に作成した場合）" do
  self.use_transactional_tests = false

  let!(:user) { User.create!(email: "limit-race@example.com", password: "password1", first_name: "a", last_name: "b") }

  after do
    CustomRoutine.where(user_id: user.id).delete_all
    user.delete
  end

  it "上限を超えて保存されない" do
    gate = Queue.new
    attempts = CustomRoutine::MAX_PER_USER + 1
    threads = attempts.times.map do |i|
      Thread.new do
        ActiveRecord::Base.connection_pool.with_connection do
          gate.pop
          CustomRoutine.new(user_id: user.id, name: "習慣#{i}", icon: "leaf").save
        end
      end
    end
    attempts.times { gate << true }

    expect(threads.map(&:value).count(true)).to eq CustomRoutine::MAX_PER_USER
    expect(CustomRoutine.where(user_id: user.id).count).to eq CustomRoutine::MAX_PER_USER
  end
end
