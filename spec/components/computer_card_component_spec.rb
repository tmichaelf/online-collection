require "rails_helper"

RSpec.describe ComputerCardComponent, type: :component do
  it "links to the computer and shows its maker, processor and status" do
    computer = create(:computer, user: create(:user, username: "michael"), name: "Compaq Presario", manufacturer: "Compaq",
      release_year: 1996, form_factor: "all_in_one", cpu: "Pentium 100", status: "needs_repair")

    render_inline(described_class.new(computer: computer))

    expect(page).to have_link(href: "/collectors/michael/computers/#{computer.id}")
    expect(page).to have_css("h3", text: "Compaq Presario")
    expect(page).to have_text("Compaq · 1996 · All-in-one")
    expect(page).to have_css(".computer-card__cpu", text: "Pentium 100")
    expect(page).to have_css(".badge.computer-status--needs-repair", text: "Needs repair")
    expect(page).to have_css(".computer-photo--placeholder svg")
  end

  it "shows the photo when there is one" do
    computer = create(:computer, photo: fixture_file_upload("front.png", "image/png"))

    render_inline(described_class.new(computer: computer))

    expect(page).to have_css("img.computer-photo[alt='Photo of #{computer.name}']")
  end
end
