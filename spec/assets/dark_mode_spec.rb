require "rails_helper"

RSpec.describe "暗い画面の色" do
  STYLESHEET = Rails.root.join("app/assets/tailwind/application.css").read
  # 塗りやイラストの色で、暗い画面でも同じでよいもの
  SAME_IN_DARK = %w[brand-3 on-light sun sage exercise meditation reading planning].freeze
  TEXT_CONTRAST = 4.5 # WCAG AA（ふつうの大きさの文字）

  def self.tokens(source) = source.scan(/--color-([\w-]+):\s*(#\h{3,6})/).to_h

  LIGHT = tokens(STYLESHEET[/@theme \{.*?\n\}/m])
  DARK = LIGHT.merge(tokens(STYLESHEET[/@media \(prefers-color-scheme: dark\) \{\s*:root \{.*?\}/m]))

  def luminance(hex)
    hex = hex.delete("#")
    hex = hex.chars.map { |c| c * 2 }.join if hex.size == 3
    r, g, b = hex.scan(/../).map { |v| v.to_i(16) / 255.0 }.map { |v| v <= 0.03928 ? v / 12.92 : ((v + 0.055) / 1.055)**2.4 }
    0.2126 * r + 0.7152 * g + 0.0722 * b
  end

  def contrast(a, b)
    high, low = [ luminance(a), luminance(b) ].sort.reverse
    (high + 0.05) / (low + 0.05)
  end

  # [文字, 背景]
  PAIRS = [
    %w[ink canvas], %w[ink card], %w[ink-body canvas], %w[ink-body card], %w[ink-muted canvas], %w[ink-muted card],
    %w[ink-muted surface-muted], %w[ink-body surface-muted], %w[accent card], %w[accent canvas], %w[accent surface-muted],
    %w[ink amber-soft], %w[ink yellow-tint], %w[ink lavender-tint], %w[lavender-deep lavender-tint], %w[sage-deep sage-tint],
    %w[sage-deep card], %w[success card], %w[danger danger-soft],
    %w[ink exercise-soft], %w[ink meditation-soft], %w[ink reading-soft], %w[ink planning-soft]
  ].freeze

  { "明るい画面" => LIGHT, "暗い画面" => DARK }.each do |name, colors|
    it "#{name}で、文字が読める明るさの差がある" do
      low = PAIRS.filter_map do |text, background|
        ratio = contrast(colors.fetch(text), colors.fetch(background))
        "#{text} / #{background}: #{ratio.round(2)}" if ratio < TEXT_CONTRAST
      end
      expect(low).to eq([])
    end

    it "#{name}で、緑のボタンの白い文字が読める" do
      %w[brand brand-2].each { |fill| expect(contrast("#ffffff", colors.fetch(fill))).to be >= TEXT_CONTRAST }
    end
  end

  it "白いボタンの上の文字は、どちらでも読める" do
    [ LIGHT, DARK ].each do |colors|
      %w[brand on-light].each { |text| expect(contrast(colors.fetch(text), "#ffffff")).to be >= TEXT_CONTRAST }
    end
  end

  it "枠線のボタンの枠は、.btn の「枠なし」より後に書いてある（先に書くと枠が消える）" do
    expect(STYLESHEET.index(".btn-outline {")).to be > STYLESHEET.index(".btn { ")
  end

  it "色を足したら、暗い画面の色も決めてある" do
    changed = DARK.reject { |key, value| LIGHT[key] == value }.keys
    expect(LIGHT.keys - changed - SAME_IN_DARK).to eq([])
  end

  it "白い面の指定は、白いボタンだけ（暗い画面で明るい文字が白に乗らないように）" do
    offenders = Dir[Rails.root.join("app/views/**/*.erb")].flat_map do |path|
      File.readlines(path).grep(/(?<![\w-])bg-white(?![\w\/-])/).reject { |line| line.match?(/text-(brand|on-light)/) }
    end
    expect(offenders).to eq([])
  end
end
