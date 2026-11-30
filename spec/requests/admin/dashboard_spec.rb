require "rails_helper"

RSpec.describe "Admin dashboard", type: :request do
  it "sends visitors to sign in" do
    get admin_root_path
    expect(response).to redirect_to(new_session_path)
  end

  it "turns away collectors who aren't superadmins" do
    sign_in_as create(:user)
    get admin_root_path
    expect(response).to redirect_to(root_path)
  end

  it "lets superadmins in" do
    sign_in_as create(:user, :superadmin)
    get admin_root_path
    expect(response).to have_http_status(:ok)
  end

  it "shows collection stats and a to-do list" do
    title = create(:title, name: "SimCity 2000", release_year: 1993, platform: "MS-DOS", publisher: nil)
    create(:title, name: "Undated", release_year: nil)
    create(:collection_item, title: title, condition: "sealed")
    sign_in_as create(:user, :superadmin)

    get admin_root_path

    expect(response.body).to include("Photograph boxes")
    expect(response.body).to include(admin_titles_path(q: { needing: "photos" }))
    expect(response.body).to include(admin_titles_path(q: { needing: "publisher" }))
    expect(response.body).to include("1990s")
    expect(response.body).to include(titles_path(decade: 1990))
    expect(response.body).to include("Undated")
    expect(response.body).to include(titles_path(platform: "MS-DOS"))
    expect(response.body).to include("Sealed")
    expect(response.body).to include("SimCity 2000")
    expect(response.body).to include("Find a title", admin_title_searches_path)
  end
end
