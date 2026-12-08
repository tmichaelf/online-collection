require "rails_helper"

RSpec.describe "Admin Find on PriceCharting", type: :request do
  let(:title) { create(:title, name: "Ultima VII: The Black Gate", edition: "Big Box") }

  def product(id, name) = { id: "pc-games/#{id}", name: }

  before do
    with_scrappa_key
    sign_in create(:user, :superadmin)
  end

  it "is closed to collectors who aren't superadmins" do
    sign_in create(:user)
    get admin_title_pricecharting_search_path(title, q: "ultima"), headers: { "Turbo-Frame" => "pricecharting_results" }
    expect(response).to redirect_to(root_path)
    get admin_title_pricecharting_preview_path(title, id: "pc-games/ultima-vii")
    expect(response).to redirect_to(root_path)
  end

  it "shows the closest games with match scores, editions and suggested searches" do
    stub_scrappa("/pricecharting/search", { items: [
      product("ultima-vii-part-two-serpent-isle", "Ultima VII Part Two: Serpent Isle"),
      product("ultima-vii-the-black-gate-big-box", "Ultima VII: The Black Gate [Big Box]")
    ] })

    get admin_title_pricecharting_link_path(title)

    page = Nokogiri::HTML(response.body)
    expect(page.css(".pc-search__chip").map(&:text)).to eq([ "Ultima VII: The Black Gate", "Ultima VII The Black Gate", "Ultima VII The Black Gate Big Box" ])
    best = page.at_css(".pc-result--best")
    expect(best.text.squish).to include("Ultima VII: The Black Gate Big Box Best match 100% name match")
    expect(page.css(".pc-result").last.text).to include("% name match")
    expect(best.at_css("a.pc-result__preview-link")["href"]).to eq(admin_title_pricecharting_preview_path(title, id: "pc-games/ultima-vii-the-black-gate-big-box"))
  end

  it "shows IGDB box covers beside games IGDB knows, once IGDB keys are set" do
    stub_scrappa("/pricecharting/search", { items: [
      product("ultima-vii-the-black-gate-big-box", "Ultima VII: The Black Gate [Big Box]"),
      product("ultima-underworld", "Ultima Underworld: The Stygian Abyss")
    ] })

    get admin_title_pricecharting_link_path(title)
    expect(response.body).not_to include("pc-result__cover")

    with_igdb_keys
    stub_igdb_token
    stub_igdb_games body_including: "search", games: [
      { id: 1, name: "Ultima VII: The Black Gate", cover: { image_id: "co2u7" } },
      { id: 2, name: "Ultima VII: Part Two - Serpent Isle", cover: { image_id: "co2u8" } }
    ]

    get admin_title_pricecharting_link_path(title)

    page = Nokogiri::HTML(response.body)
    expect(page.css(".pc-result__cover").size).to eq(2)
    expect(page.at_css(".pc-result--best .pc-result__cover img")["src"]).to eq("https://images.igdb.com/igdb/image/upload/t_cover_small_2x/co2u7.jpg")
    expect(page.css(".pc-result__cover img").size).to eq(1)
  end

  it "still lists the games when IGDB doesn't answer" do
    stub_scrappa("/pricecharting/search", { items: [ product("ultima-vii-the-black-gate", "Ultima VII: The Black Gate") ] })
    with_igdb_keys
    stub_igdb_token
    stub_request(:post, "#{GameMetadata::Igdb::API_URL}/games").to_timeout

    get admin_title_pricecharting_link_path(title)

    expect(response.body).to include("Ultima VII: The Black Gate")
    expect(response.body).not_to include("pc-result__cover")
  end

  it "searches as you type into the results frame, and back on the page without the frame" do
    stub_scrappa("/pricecharting/search", { items: [ product("ultima-vii-the-forge-of-virtue", "Ultima VII: The Forge of Virtue") ] }, query: hash_including("query" => "forge of virtue"))

    get admin_title_pricecharting_search_path(title, q: " forge  of virtue "), headers: { "Turbo-Frame" => "pricecharting_results" }

    expect(response.body).to include(%(<turbo-frame id="pricecharting_results">), "1 PC game for “forge of virtue”", "Ultima VII: The Forge of Virtue")
    expect(response.body).not_to include("<html")

    get admin_title_pricecharting_search_path(title, q: "forge of virtue")
    expect(response).to redirect_to(admin_title_pricecharting_link_path(title, q: "forge of virtue"))

    get admin_title_pricecharting_link_path(title, q: "forge of virtue")
    expect(response.body).to include(%(value="forge of virtue"), "Ultima VII: The Forge of Virtue")
  end

  it "asks for more letters before searching, and says when PriceCharting can't be reached" do
    get admin_title_pricecharting_search_path(title, q: "u"), headers: { "Turbo-Frame" => "pricecharting_results" }
    expect(response.body).to include("Type at least two letters")

    stub_request(:get, %r{scrappa\.co/api/pricecharting/search}).to_return_json(status: 503,
      body: { success: false, error: { code: "PARSER_DRIFT", message: "The PriceCharting response could not be read.", retryable: false } })
    stub_request(:get, %r{scrappa\.co/api/pricecharting/product}).to_return(status: 404)
    get admin_title_pricecharting_search_path(title, q: "ultima"), headers: { "Turbo-Frame" => "pricecharting_results" }
    expect(response.body).to include("Couldn't search PriceCharting just now", "The PriceCharting response could not be read. (PARSER_DRIFT)")
  end

  it "finds the game's page by name when PriceCharting's search fails" do
    stub_request(:get, %r{scrappa\.co/api/pricecharting/search}).to_return_json(status: 503, body: { success: false, error: { code: "PARSER_DRIFT" } })
    stub_request(:get, %r{scrappa\.co/api/pricecharting/product}).to_return(status: 404)
    stub_scrappa("/pricecharting/product", { product: { name: "Caesar III", prices: { cib: { amount: 30 } } } }, query: { "id" => "pc-games/caesar-iii" })

    get admin_title_pricecharting_search_path(title, q: "Caesar III"), headers: { "Turbo-Frame" => "pricecharting_results" }

    expect(response.body).to include("1 PC game for “Caesar III”", "Caesar III", "pricecharting.com/game/pc-games/caesar-iii")
  end

  it "previews a game's prices, and names the linked game" do
    stub_scrappa("/pricecharting/product", { product: { name: "Ultima VII: The Black Gate [Big Box]", prices: {
      cib: { amount: 89.99, currency: "USD" }, used: { amount: 24.5, currency: "USD" }
    } } }, query: { "id" => "pc-games/ultima-vii-the-black-gate-big-box" })

    get admin_title_pricecharting_preview_path(title, id: "pc-games/ultima-vii-the-black-gate-big-box")
    expect(response.body).to include(%(<turbo-frame id="pricecharting_preview_pc-games-ultima-vii-the-black-gate-big-box">))
    expect(Nokogiri::HTML(response.body).css(".pc-preview__value").map { |value| value.text.squish }).to eq([ "Complete in box $89.99", "Loose $24.50" ])

    get admin_title_pricecharting_preview_path(title, id: "pc-games/ultima-vii-the-black-gate-big-box", frame: "pricecharting_preview_linked", named: 1)
    expect(response.body).to include(%(<turbo-frame id="pricecharting_preview_linked">), ">Ultima VII: The Black Gate [Big Box]</a>")
  end

  it "only previews PC games" do
    get admin_title_pricecharting_preview_path(title, id: "super-nintendo/ultima-vii")
    expect(response).to have_http_status(:bad_request)
  end

  it "shows the linked game's prices loading lazily" do
    title.update!(pricecharting_id: "pc-games/ultima-vii-the-black-gate-big-box")
    stub_scrappa("/pricecharting/search", { items: [] })

    get admin_title_pricecharting_link_path(title)

    frame = Nokogiri::HTML(response.body).at_css("turbo-frame#pricecharting_preview_linked")
    expect(frame["loading"]).to eq("lazy")
    expect(frame["src"]).to include("named=1")
    expect(response.body).to include("Remove link")
  end
end
