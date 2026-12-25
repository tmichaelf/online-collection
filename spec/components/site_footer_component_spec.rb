require "rails_helper"

RSpec.describe SiteFooterComponent, type: :component do
  it "links the archive's sections and shows the copyright year" do
    render_with_user(nil)

    expect(page).to have_link("Titles", href: "/titles")
    expect(page).to have_link("History Time", href: "/history-time")
    expect(page).to have_link("Sign in", href: "/users/sign_in")
    expect(page).to have_link("Sign up", href: "/users/sign_up")
    expect(page).to have_text("© 2026 Game Box Archive")
  end

  it "links a signed in collector's own pages instead of sign in" do
    render_with_user(create(:user, username: "michael"))

    expect(page).to have_link("My collection", href: "/collectors/michael")
    expect(page).to have_link("Wantlist", href: "/collectors/michael/wantlist")
    expect(page).not_to have_link("Sign in")
  end

  it "asks for feature requests by email" do
    render_with_user(nil)

    href = "mailto:michaelferretti.new@gmail.com?subject=Game%20Box%20Archive%20feature%20request"
    expect(page).to have_css(".site-footer__cta h2", text: "Request a feature")
    expect(page).to have_link("Email a feature request", href: href)
    expect(page).to have_link("michaelferretti.new@gmail.com", href: href)
  end

  def render_with_user(user)
    render_inline(described_class.new(user: user, year: 2026))
  end
end
