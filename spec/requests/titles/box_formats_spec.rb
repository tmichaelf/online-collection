require "rails_helper"

RSpec.describe "Big and small box shelves", type: :request do
  before do
    create(:title, name: "Ultima VII", release_year: 1992)
    create(:title, :small_box, name: "Ultima IX", release_year: 1999)
  end

  it "shelves big boxes by default, with tabs to the small boxes" do
    get titles_path

    expect(response.body).to include("Ultima VII</h3>")
    expect(response.body).not_to include("Ultima IX</h3>")
    expect(response.body).to include("box-format-tabs")
    expect(response.body).to include("1 title")
  end

  it "shelves the small boxes apart, keeping searches and filters among them" do
    get titles_path, params: { box_format: "small_box", q: "ultima" }

    expect(response.body).to include("Ultima IX</h3>")
    expect(response.body).not_to include("Ultima VII</h3>")
    expect(response.body).to include('name="box_format" value="small_box"')
    expect(response.body).not_to include("title-card__tag")
  end

  it "shows big boxes for a box format it doesn't know" do
    get titles_path, params: { box_format: "jewel_case" }
    expect(response.body).to include("Ultima VII</h3>")
  end

  it "leaves out the tabs while the archive has no small boxes" do
    Title.small_box.destroy_all
    get titles_path
    expect(response.body).not_to include("box-format-tabs")
  end

  it "says on the title page which box it is, linking to its shelves" do
    title = Title.find_by!(name: "Ultima IX")
    get polymorphic_path(title)
    expect(response.body).to include(%(href="/titles?box_format=small_box"))
  end

  it "keeps the typeahead within the chosen box format" do
    get title_searches_path, params: { q: "ultima", box_format: "small_box" }, headers: { "Turbo-Frame" => "title_search_results" }
    expect(response.body).to include("Ultima IX")
    expect(response.body).not_to include("Ultima VII")
  end
end
