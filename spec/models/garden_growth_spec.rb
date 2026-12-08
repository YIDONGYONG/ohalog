require "rails_helper"

RSpec.describe GardenGrowth do
  def stage(mornings) = described_class.new(mornings).stage

  it "迎えた朝の数で段階が決まる（境目を含む）" do
    expect(stage(0)).to eq(:seed)
    expect(stage(1)).to eq(:sprout)
    expect(stage(6)).to eq(:sprout)
    expect(stage(7)).to eq(:leaf)
    expect(stage(14)).to eq(:flower)
    expect(stage(29)).to eq(:flower)
    expect(stage(30)).to eq(:tree)
    expect(stage(1000)).to eq(:tree)
  end

  it "次の段階までの回数を返す。最後の段階では nil" do
    g = described_class.new(5)
    expect(g.next_stage).to eq(:leaf)
    expect(g.mornings_to_next).to eq(2)
    expect(g).not_to be_last_stage

    last = described_class.new(30)
    expect(last.next_stage).to be_nil
    expect(last.mornings_to_next).to be_nil
    expect(last).to be_last_stage
  end

  it "朝の数は減らないので、段階は戻らない（休んでも木は消えない）" do
    stages = [ 0, 1, 7, 14, 30 ].map { |n| described_class::STAGES.index { |s| s[:key] == stage(n) } }
    expect(stages).to eq(stages.sort)
  end

  it "すべての段階の文言が用意されている" do
    described_class::STAGES.each do |s|
      expect(I18n.exists?("garden.stages.#{s[:key]}.name")).to be(true)
      expect(I18n.exists?("garden.stages.#{s[:key]}.body")).to be(true)
    end
  end
end
