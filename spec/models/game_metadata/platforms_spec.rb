require "rails_helper"

RSpec.describe GameMetadata::Platforms do
  it "uses the archive's names and prefers the platform a big box most likely shipped for" do
    expect(described_class.pick([ "PC (Microsoft Windows)", "DOS", "PlayStation" ])).to eq("MS-DOS")
    expect(described_class.pick([ "macOS", "Microsoft Windows" ])).to eq("Windows")
    expect(described_class.pick([ "PlayStation", "Sega Saturn" ])).to eq("PlayStation")
    expect(described_class.pick([ nil ])).to be_nil
  end
end
