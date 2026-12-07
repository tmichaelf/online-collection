require "rails_helper"

# The Settings page can hide titles without box photos from visitors. Superadmins still see them.
RSpec.describe "Titles hidden for want of photos", type: :request do
  def photo
    Rack::Test::UploadedFile.new(file_fixture("front.png"), "image/png")
  end

  let!(:shown) { create(:title, name: "Ultima VII", series: "Ultima", front_image: photo) }
  let!(:hidden) { create(:title, name: "Ultima VIII", series: "Ultima") }

  before { Setting.instance.update!(title_visibility: "photographed") }

  it "leaves hidden titles off the title index and its filters" do
    hidden.update!(publisher: "Hidden Press")

    get titles_path

    expect(response.body).to include("Ultima VII</h3>")
    expect(response.body).not_to include("Ultima VIII")
    expect(response.body).not_to include("Hidden Press")
  end

  it "answers not found for a hidden title's page" do
    get polymorphic_path(hidden)
    expect(response).to have_http_status(:not_found)

    sign_in create(:user)
    get polymorphic_path(hidden)
    expect(response).to have_http_status(:not_found)
  end

  it "lets superadmins see hidden titles on the index and their pages" do
    sign_in create(:user, :superadmin)

    get titles_path
    expect(response.body).to include("Ultima VIII</h3>")

    get polymorphic_path(hidden)
    expect(response).to have_http_status(:ok)
  end

  it "tags hidden titles for superadmins, on the index and the title page" do
    sign_in create(:user, :superadmin)

    get titles_path
    expect(response.body).to include("1 title tagged Hidden is left out for visitors")
    expect(response.body.scan('class="title-card__hidden"').size).to eq(1)

    get polymorphic_path(hidden)
    expect(response.body).to include("Hidden from visitors")

    get polymorphic_path(shown)
    expect(response.body).not_to include("Hidden from visitors")
  end

  it "tags nothing for superadmins while every title is shown" do
    Setting.instance.update!(title_visibility: "every_title")
    sign_in create(:user, :superadmin)

    get titles_path
    expect(response.body).not_to include("title-card__hidden")
    expect(response.body).not_to include("tagged Hidden")
  end

  it "tags nothing for visitors" do
    get titles_path
    expect(response.body).not_to include("tagged Hidden")
  end

  it "shows every title again once the setting is back to every title" do
    Setting.instance.update!(title_visibility: "every_title")

    get polymorphic_path(hidden)
    expect(response).to have_http_status(:ok)
  end

  it "leaves hidden titles off related titles and the expansions shelf" do
    expansion = create(:title, name: "The Black Gate Addon", base_title: shown)
    get polymorphic_path(shown)

    expect(response.body).not_to include("Ultima VIII")
    expect(response.body).not_to include(expansion.name)
  end

  it "names a hidden base game on an expansion's page without linking to it" do
    expansion = create(:title, name: "Forge of Virtue", base_title: hidden, front_image: photo)

    get polymorphic_path(expansion)

    expect(response.body).to include("Expansion for Ultima VIII")
    expect(response.body).not_to include(%(href="#{polymorphic_path(hidden)}"))
  end

  it "leaves hidden titles off collections, wantlists and their counts" do
    collector = create(:user, username: "fretts")
    create(:collection_item, user: collector, title: shown)
    create(:collection_item, user: collector, title: hidden)
    create(:want, user: collector, title: create(:title, name: "Ultima IX"))

    get collector_path(collector)
    expect(response.body).to include("Ultima VII</h3>")
    expect(response.body).not_to include("Ultima VIII")
    expect(response.body).to match(%r{Collection <span class="collector-nav__count">1</span>})
    expect(response.body).to match(%r{Wantlist <span class="collector-nav__count">0</span>})

    get collector_wantlist_path(collector)
    expect(response.body).not_to include("Ultima IX")
  end

  it "won't add a hidden title to a collection or wantlist" do
    sign_in create(:user)

    post title_collection_item_path(hidden), params: { collection_item: { condition: "complete" } }
    expect(response).to have_http_status(:not_found)

    # The not found answer writes no session cookie, so sign in again for the next request.
    sign_in create(:user)
    post title_want_path(hidden)
    expect(response).to have_http_status(:not_found)
  end

  it "leaves hidden titles off the home page's demo collection" do
    demo = create(:user, username: Rails.configuration.x.demo_collector)
    create(:collection_item, user: demo, title: shown)
    create(:collection_item, user: demo, title: hidden)

    get root_path

    expect(response.body).to include("Ultima VII</h3>")
    expect(response.body).not_to include("Ultima VIII")
  end
end
