require "rails_helper"

RSpec.describe "Account menu", type: :system do
  it "keeps Account, Wantlist and Sign out under the username until it is opened" do
    collector = create(:user, username: "michael")
    sign_in_as collector
    visit titles_path

    within(".site-header") do
      expect(page).to have_css(".account-menu__toggle", text: "michael")
      expect(page).to have_no_link("Account")
      expect(page).to have_no_link("Wantlist")
      expect(page).to have_no_button("Sign out")
    end

    within_account_menu { click_on "Account" }
    expect(page).to have_current_path(edit_user_registration_path)

    within_account_menu { click_on "Sign out" }
    expect(page).to have_no_css(".account-menu")
    expect(page).to have_link("Sign in")
  end
end
