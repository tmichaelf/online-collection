require "rails_helper"

# The "On this page" nav on the title page and the admin title form must only link to
# sections the page shows, and every one of those links must land on something.
RSpec.describe "Title section nav", type: :request do
  def section_nav_links
    document = Nokogiri::HTML(response.body)
    links = document.css("nav.section-nav a").map { |link| [ link["href"].delete_prefix("#"), link.text ] }
    links.each { |id, label| expect(document.at_css("##{id}")).to be_present, "#{label} links to ##{id}, which isn't on the page" }
    links.map(&:last)
  end

  it "links each section the title page shows, and nothing it doesn't" do
    title = create(:title, name: "Wing Commander", description: "Space combat.", box_contents: "Manual\nBlueprints")
    create(:collection_item, title: title)

    get title_path(title)
    follow_redirect! if response.redirect?

    expect(section_nav_links).to eq([ "Overview", "About the game", "In the box", "Held in collections" ])
  end

  it "adds the collector's own copy and admin notes for those who see them" do
    title = create(:title, name: "Wing Commander", system_requirements: "IBM PC\n640K RAM", admin_notes: "Rescan bottom")
    sign_in create(:user, :superadmin)

    get title_path(title)
    follow_redirect! if response.redirect?

    expect(section_nav_links).to eq([ "Overview", "Admin notes", "System requirements", "Your copy" ])
  end

  it "leaves the nav off a title page with nothing below the overview" do
    get title_path(create(:title))
    follow_redirect! if response.redirect?
    expect(response.body).not_to include("section-nav__link")
  end

  it "links every part of the admin title form" do
    sign_in create(:user, :superadmin)

    get edit_admin_title_path(create(:title))
    expect(section_nav_links).to eq([ "Admin notes", "Details", "About the game", "This copy", "References", "Market value",
      "Add photos in bulk", "Box photos", "Opening cover", "Flip-up cover", "Box size", "Delete title" ])

    get new_admin_title_path
    expect(section_nav_links).not_to include("Delete title")
  end
end
