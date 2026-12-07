require "rails_helper"

RSpec.describe "Collecting", type: :system do
  it "signs up, adds a title and shows it on the public collection page" do
    create(:title, name: "Day of the Tentacle")

    visit new_user_registration_path
    fill_in "Username", with: "tentaclefan"
    fill_in "Email address", with: "fan@example.com"
    fill_in "Password", with: "password123"
    fill_in "Password confirmation", with: "password123"
    click_on "Create account"

    within(".site-header") { click_on "Titles" }
    click_on "Day of the Tentacle"
    select "Sealed", from: "Condition"
    click_on "Add to my collection"
    expect(page).to have_text("Added to your collection.")

    # Trix keeps what's typed in a hidden field, which rack_test fills in directly.
    find("input[name='collection_item[notes]']", visible: false).set("<div>The verb bar is <em>so</em> much friendlier</div>")
    click_on "Save"
    expect(page).to have_css(".collector-notes__body em", text: "so")

    within_account_menu { click_on "Sign out" }
    visit collector_path("tentaclefan")
    expect(page).to have_text("Day of the Tentacle")
    expect(page).to have_text("Sealed")

    click_on "Day of the Tentacle"
    expect(page).to have_text("The verb bar is so much friendlier")
    expect(page).not_to have_field("Condition")
  end

  it "wants a title, then finds it and adds it to the collection" do
    create(:title, name: "Darklands")
    collector = create(:user, username: "michael")
    sign_in_as collector

    visit titles_path
    click_on "Darklands"
    click_on "Want"
    expect(page).to have_text("Added to your wantlist.")

    within_account_menu { click_on "Wantlist" }
    expect(page).to have_css(".title-card__name", text: "Darklands")

    click_on "Darklands"
    click_on "Add to my collection"
    expect(page).to have_text("Added to your collection.")
    expect(page).not_to have_css(".want-button")

    visit collector_wantlist_path(collector)
    expect(page).to have_text("Nothing on your wantlist yet.")
  end
end
