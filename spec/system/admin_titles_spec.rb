require "rails_helper"

RSpec.describe "Managing titles", type: :system do
  it "lets a superadmin add a title with box photos that visitors can see" do
    sign_in_as create(:user, :superadmin)

    click_on "Admin"
    within(".admin-nav") { click_on "Titles" }
    click_on "New title"
    fill_in "Name", with: "Day of the Tentacle"
    fill_in "Publisher", with: "LucasArts"
    attach_file "Front", file_fixture("front.png")
    attach_file "Left side", file_fixture("side.png")
    click_on "Create Title"

    expect(page).to have_text("Day of the Tentacle is in the archive")
    expect(page).to have_link("Remove photo", count: 2)

    within(".title-form__actions") { click_on "Add another title" }
    expect(page).to have_css("h1", text: "New title")
    expect(page).to have_field("Name")
    visit edit_admin_title_path(Title.find_by!(name: "Day of the Tentacle"))

    within_account_menu { click_on "Sign out" }
    visit titles_path
    click_on "Day of the Tentacle"
    expect(page).to have_css("figcaption", text: "Front")
    expect(page).to have_css("figcaption", text: "Left side")
  end
end

RSpec.describe "Refreshing a title's metadata", type: :system do
  it "lets a superadmin pick which new details to take" do
    title = create(:title, name: "Doom", release_year: 1993, publisher: "id Software", box_contents: "Two floppies")
    doom = GameMetadata::Game.new(id: "igdb-673", source: "IGDB", name: "Doom", release_year: 1993, publisher: "GT Interactive",
      themes: [ "Action", "Horror" ], url: "https://www.igdb.com/games/doom")
    allow(GameMetadata).to receive(:search).with("Doom").and_return([ doom ])
    allow(GameMetadata).to receive(:find).with("igdb-673").and_return(doom)
    sign_in_as create(:user, :superadmin)

    visit edit_admin_title_path(title)
    click_on "Refresh metadata"
    uncheck "Publisher"
    click_on "Update ticked fields"

    expect(page).to have_text("Updated themes from IGDB.")
    expect(title.reload).to have_attributes(themes: "Action, Horror", publisher: "id Software", box_contents: "Two floppies")
  end
end
