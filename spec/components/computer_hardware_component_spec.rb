require "rails_helper"

RSpec.describe ComputerHardwareComponent, type: :component do
  it "shows each filled-in part, with several entries as a list" do
    computer = build(:computer, cpu: "Intel 486DX2 66 MHz", expansion_cards: "Roland MPU-401\nUSRobotics modem", storage: "540 MB Caviar")

    render_inline(described_class.new(computer: computer))

    expect(page).to have_css(".computer-hardware__part", count: 3)
    expect(page).to have_css("dt", text: "Processor")
    expect(page).to have_css("dd", text: "Intel 486DX2 66 MHz")
    expect(page).to have_css(".computer-hardware__list li", count: 2)
    expect(page).to have_css("dd", exact_text: "540 MB Caviar")
  end

  it "renders nothing without hardware" do
    render_inline(described_class.new(computer: build(:computer)))
    expect(page).not_to have_css(".computer-hardware")
  end
end
