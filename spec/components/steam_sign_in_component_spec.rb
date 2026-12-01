require "rails_helper"

RSpec.describe SteamSignInComponent, type: :component do
  it "renders a button that POSTs to the Steam sign-in, outside Turbo" do
    render_inline(described_class.new(label: "Sign up with Steam", divider: true))
    expect(page).to have_css("form[action='/users/auth/steam'][method='post'][data-turbo='false'] button.steam-sign-in", text: "Sign up with Steam")
    expect(page).to have_css(".sign-in-divider", text: "or with email")
  end

  it "leaves out the divider by default" do
    render_inline(described_class.new(label: "Connect Steam"))
    expect(page).not_to have_css(".sign-in-divider")
  end

  it "renders nothing without a Steam Web API key" do
    allow(described_class).to receive(:available?).and_return(false)
    render_inline(described_class.new)
    expect(page).not_to have_css("button")
  end
end
