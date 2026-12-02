require "rails_helper"

RSpec.describe HistoryTime::RomanNumeral do
  it "reads and writes volume numerals" do
    { "I" => 1, "IV" => 4, "IX" => 9, "XIV" => 14, "XVII" => 17, "XL" => 40 }.each do |numeral, number|
      expect(described_class.parse(numeral)).to eq(number)
      expect(described_class.format(number)).to eq(numeral)
    end
  end

  it "ignores anything that isn't a numeral" do
    expect(described_class.parse("12")).to be_nil
    expect(described_class.parse("")).to be_nil
  end
end
