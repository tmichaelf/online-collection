require "rails_helper"

# The parts of the page that fold away on small screens. The stylesheets hide what a toggle
# controls while its aria-expanded is "false"; the disclosure controller flips it.
RSpec.describe "Small screen menus", type: :request do
  def page
    Capybara.string(response.body)
  end

  it "gives the site header a menu button that controls its links" do
    get titles_path

    expect(page).to have_css("header[data-controller='disclosure'] button[data-action='disclosure#toggle'][aria-expanded='false'][aria-controls='site-nav'] + nav#site-nav")
  end

  context "when signed in as a superadmin" do
    before { sign_in create(:user, :superadmin) }

    it "gives admin lists a button that controls their filters" do
      get admin_titles_path

      expect(page).to have_css(".admin-sidebar button[aria-expanded='false'][aria-controls='filters_sidebar_section']", text: "Filters")
      expect(page).to have_css(".admin-sidebar #filters_sidebar_section")
    end

    it "says when a filter is already on" do
      get admin_titles_path(q: { name_cont: "ultima" })

      expect(page).to have_button("Change filters")
    end

    it "leaves the title form's notes sidebar without one" do
      get edit_admin_title_path(create(:title))

      expect(page).to have_css(".admin-notes-sidebar")
      expect(page).to have_no_css(".admin-sidebar__toggle")
    end
  end
end
