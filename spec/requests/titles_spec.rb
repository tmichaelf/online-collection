require "rails_helper"

RSpec.describe "Titles", type: :request do
  before do
    create(:title, name: "Ultima VII", publisher: "Origin Systems", genre: "RPG")
    create(:title, name: "SimCity 2000", publisher: "Maxis", genre: "Simulation")
  end

  it "searches titles" do
    get titles_path, params: { q: "ultim" }
    expect(response.body).to include("Ultima VII")
    expect(response.body).not_to include("SimCity 2000</h3>")
    expect(response.body).to include("1 title")
  end

  it "filters titles and keeps the chosen filter selected" do
    get titles_path, params: { publisher: "Maxis" }
    expect(response.body).to include("SimCity 2000")
    expect(response.body).not_to include("Ultima VII</h3>")
    expect(response.body).to include('<option selected="selected" value="Maxis">Maxis</option>')
  end

  it "shelves the titles by year, showing only years that have titles" do
    create(:title, name: "Loom", release_year: 1990)
    create(:title, name: "Archon", release_year: nil)

    get titles_path

    expect(response.body.scan(/<h2 id="shelf-([^"]+)"/).flatten).to eq(%w[ 1990 1992 undated ])
    expect(response.body).not_to include("shelf-1991")

    get titles_path, params: { sort: "newest" }
    expect(response.body.scan(/<h2 id="shelf-([^"]+)"/).flatten).to eq(%w[ 1992 1990 undated ])
  end

  it "regroups the shelves over the search results" do
    create(:title, name: "Ultima Underworld", release_year: 1993)
    create(:title, name: "Doom", release_year: 1994)

    get titles_path, params: { q: "ultima" }

    expect(response.body.scan(/<h2 id="shelf-([^"]+)"/).flatten).to eq(%w[ 1992 1993 ])
    expect(response.body).not_to include("Doom")
  end

  it "says when nothing matches" do
    get titles_path, params: { q: "zork" }
    expect(response.body).to include("No titles match those filters.")
  end

  it "pages through titles" do
    stub_const("Pagination::PER_PAGE", 1)
    get titles_path, params: { genre: "", page: 2 }
    expect(response.body).to include("Page 2 of 2")
    expect(response.body).to include("SimCity 2000").or include("Ultima VII")
  end

  it "marks titles whose cover opens without a query per title" do
    photo = -> { fixture_file_upload("front.png", "image/png") }
    create(:title, name: "Wing Commander", front_image: photo.call, inner_left_image: photo.call)
    create(:title, name: "Darklands", front_image: photo.call, inner_top_image: photo.call, inner_bottom_image: photo.call)
    get titles_path # warm up

    queries = []
    counter = ->(*, payload) { queries << payload[:sql] unless payload[:name].in?(%w[ SCHEMA CACHE ]) || payload[:cached] }
    ActiveSupport::Notifications.subscribed(counter, "sql.active_record") { get titles_path }
    baseline = queries.size

    create(:title, name: "Ultima Underworld", front_image: photo.call, inner_right_image: photo.call)
    queries.clear
    ActiveSupport::Notifications.subscribed(counter, "sql.active_record") { get titles_path }

    expect(queries.size).to eq(baseline)
    expect(response.body.scan("title-card__flip-cover--side").size).to eq(2)
    expect(response.body.scan("title-card__flip-cover--up").size).to eq(1)
  end

  it "widens the layout on a title's page only" do
    title = Title.first
    get title_path(title, slug: title.slug)
    expect(response.body).to include('<body class="page--wide">')

    get titles_path
    expect(response.body).not_to include("page--wide")
  end

  it "shows the 3D viewer on a title with a front photo" do
    title = create(:title, front_image: fixture_file_upload("front.png", "image/png"))
    get polymorphic_path(title)
    expect(response.body).to include('data-controller="box-viewer"')
  end

  it "shows the full archive record on a title's page" do
    title = create(:title, name: "Wing Commander", series: "Wing Commander", released_on: Date.new(1990, 9, 26), edition: "First edition",
      description: "Fly for the Terran Confederation.", box_contents: "Manual\nClaw Marks magazine", system_requirements: "640K RAM",
      wikipedia_url: "https://en.wikipedia.org/wiki/Wing_Commander_(video_game)",
      storyline: "The Kilrathi threaten the Vega Sector.", alternative_names: "Squadron\nWing Commander I", designers: "Chris Roberts",
      front_image: fixture_file_upload("front.png", "image/png"))
    create(:title, name: "Wing Commander II", series: "Wing Commander")
    create(:collection_item, title: title, user: create(:user, username: "michael"))

    get polymorphic_path(title)

    expect(response.body).to include("Record No. #{title.record_number}")
    expect(response.body).to include("September 26, 1990", "First edition", "Fly for the Terran Confederation.")
    expect(response.body).to include("<li>Claw Marks magazine</li>", "<li>640K RAM</li>")
    expect(response.body).to include("The Kilrathi threaten the Vega Sector.", "Squadron · Wing Commander I", "Chris Roberts")
    expect(response.body).to include("Scan record", "Held in collections", "/collectors/michael")
    expect(response.body).to include("Related titles", "Wing Commander II")
    expect(response.body).to include('href="https://en.wikipedia.org/wiki/Wing_Commander_(video_game)"')
  end

  it "links an expansion to its base game and shelves the expansions on the base game's page" do
    ultima = create(:title, name: "Ultima VII")
    forge = create(:title, name: "The Forge of Virtue", base_title: ultima)

    get polymorphic_path(forge)
    expect(response.body).to include("Expansion for", %(href="#{polymorphic_path(ultima)}"), "Ultima VII and its expansions")

    get polymorphic_path(ultima)
    expect(response.body).to include(%(id="expansions-heading">Expansions<), "The Forge of Virtue")
  end

  it "leaves out sections a title has nothing for" do
    title = create(:title, publisher: "Solo", developer: nil)
    get polymorphic_path(title)
    expect(response.body).not_to include("In the box", "System requirements", "Scan record", "Related titles", "Gameplay", "Credits", "Also known as")
  end

  describe "title links" do
    let(:title) { create(:title, name: "Caesar III") }

    it "puts the slug in its own path segment" do
      expect(polymorphic_path(title)).to eq("/titles/#{title.id}/caesar-iii")
      get "/titles/#{title.id}/caesar-iii"
      expect(response).to have_http_status(:ok)
    end

    it "redirects old id-slug links permanently" do
      get "/titles/#{title.id}-caesar-iii"
      expect(response).to redirect_to("/titles/#{title.id}/caesar-iii")
      expect(response).to have_http_status(:moved_permanently)
    end

    it "redirects a missing or out-of-date slug and keeps the query string" do
      get "/titles/#{title.id}"
      expect(response).to redirect_to("/titles/#{title.id}/caesar-iii")

      get "/titles/#{title.id}/caesar-2?tab=photos"
      expect(response).to redirect_to("/titles/#{title.id}/caesar-iii?tab=photos")
    end

    it "is not found for an unknown id" do
      get "/titles/0/caesar-iii"
      expect(response).to have_http_status(:not_found)
    end
  end

  it "links superadmins, and only superadmins, from a title's page to its admin page" do
    title = create(:title)

    get polymorphic_path(title)
    expect(response.body).not_to include(edit_admin_title_path(title))

    sign_in create(:user)
    get polymorphic_path(title)
    expect(response.body).not_to include(edit_admin_title_path(title))

    sign_in create(:user, :superadmin)
    get polymorphic_path(title)
    expect(response.body).to include(%(href="#{edit_admin_title_path(title)}"), "Edit in admin")
  end

  it "shows admin notes to superadmins only" do
    title = create(:title, name: "Ultima VII", admin_notes: "<div>Rescan bottom</div>")

    get polymorphic_path(title)
    expect(response.body).not_to include("Rescan bottom")

    sign_in create(:user)
    get polymorphic_path(title)
    expect(response.body).not_to include("Rescan bottom")

    sign_in create(:user, :superadmin)
    get polymorphic_path(title)
    expect(response.body).to include("Admin notes", "Rescan bottom", %(href="#{edit_admin_title_path(title, anchor: "admin-notes")}"))
  end

  it "shows collectors' notes to everyone" do
    title = create(:title, name: "Ultima VI")
    create(:collection_item, title: title, user: create(:user, username: "michael"), notes: "<div>The later mechanics aren't <em>quite</em> there yet</div>")

    get polymorphic_path(title)
    expect(response.body).to include("Collector notes", "<em>quite</em>", %(href="/collectors/michael"))
  end

  it "gives signed-in collectors the notes editor and visitors neither the form nor the editor" do
    title = create(:title)

    get polymorphic_path(title)
    expect(response.body).not_to include("trix-editor", "Your notes")

    sign_in create(:user)
    get polymorphic_path(title)
    expect(response.body).to include("trix-editor", "Your notes", "Everyone who views this title can read these")
    expect(response.body).to match(/<script type="module">\s*import "trix"/)
  end

  describe "wanting a title" do
    let(:title) { create(:title, name: "Darklands") }
    let(:collector) { create(:user, username: "michael") }

    it "offers signed-in collectors a Want button, and visitors none" do
      get polymorphic_path(title)
      expect(response.body).not_to include("want-button")

      sign_in collector
      get polymorphic_path(title)
      expect(response.body).to include("Add Darklands to my wantlist")
    end

    it "shows a wanted title as on the wantlist" do
      create(:want, user: collector, title: title)
      sign_in collector

      get polymorphic_path(title)

      expect(response.body).to include("Remove Darklands from my wantlist")
    end

    it "offers no Want button for a title the collector owns" do
      create(:collection_item, user: collector, title: title)
      sign_in collector

      get polymorphic_path(title)

      expect(response.body).not_to include("want-button")
    end

    it "lists who wants the title" do
      create(:want, user: collector, title: title)

      get polymorphic_path(title)

      expect(Nokogiri::HTML(response.body).at_css("#section-wanted-by + .title-wants a[href='/collectors/michael/wantlist']")).to be_present
    end
  end
end
