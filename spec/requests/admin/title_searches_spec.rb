require "rails_helper"

RSpec.describe "Admin title search", type: :request do
  let(:frame_headers) { { "Turbo-Frame" => "title_search_results" } }

  it "is closed to collectors who aren't superadmins" do
    sign_in_as create(:user)
    get admin_title_searches_path(q: "Ultima"), headers: frame_headers
    expect(response).to redirect_to(root_path)
  end

  context "as a superadmin" do
    before { sign_in_as create(:user, :superadmin) }

    it "answers the frame with matching titles, each linking to its admin page" do
      ultima = create(:title, name: "Ultima VII", release_year: 1992, platform: "MS-DOS")
      create(:title, name: "Loom")

      get admin_title_searches_path(q: "ultima"), headers: frame_headers

      expect(response).to have_http_status(:ok)
      expect(response.body).to include(%(<turbo-frame id="title_search_results"), "Ultima VII", "1992 · MS-DOS", edit_admin_title_path(ultima))
      expect(response.body).not_to include("Loom")
      expect(response.body).to include(admin_titles_path(q: { name_cont: "ultima" }))
    end

    it "shows the first few and offers the rest in the title list" do
      create_list(:title, Admin::TitleSearchesController::LIMIT + 2)

      get admin_title_searches_path(q: "big box"), headers: frame_headers

      expect(response.body.scan("title-search__result").size).to eq(Admin::TitleSearchesController::LIMIT)
      expect(response.body).to include("See all 10 matches")
    end

    it "says when nothing matches" do
      get admin_title_searches_path(q: "Zzyzx"), headers: frame_headers
      expect(response.body).to include("No titles match “Zzyzx”.", new_admin_title_path)
    end

    it "sends a search made without the frame to the full title list" do
      get admin_title_searches_path(q: "Ultima")
      expect(response).to redirect_to(admin_titles_path(q: { name_cont: "Ultima" }))
    end
  end
end
