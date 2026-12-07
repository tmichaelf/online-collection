require "rails_helper"

RSpec.describe AccountMenuComponent, type: :component do
  it "shows the username and holds the account, wantlist and sign out items" do
    user = create(:user, username: "michael")

    render_inline(described_class.new(user: user))

    expect(page).to have_css("details.account-menu:not([open]) summary", text: "michael")
    expect(page).to have_link("Account", href: "/users/edit", visible: :all)
    expect(page).to have_link("Wantlist", href: "/collectors/michael/wantlist", visible: :all)
    expect(page).to have_css("form[action='/users/sign_out'] input[name='_method'][value='delete']", visible: :all)
    expect(page).to have_button("Sign out", visible: :all)
  end
end
