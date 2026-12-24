require "rails_helper"

RSpec.describe TitleFiltersComponent, type: :component do
  let(:options) { { publishers: [ "Maxis" ], genres: [ "RPG" ], platforms: [ "MS-DOS" ], decades: [ 1980, 1990 ] } }

  it "renders the search box and filters with the current choices" do
    render_inline(described_class.new(filters: { "q" => "ultima", "decade" => "1990" }.with_indifferent_access, options: options))
    expect(page).to have_field("Search titles", with: "ultima")
    expect(page).to have_select("Publisher", options: [ "Any publisher", "Maxis" ])
    expect(page).to have_select("Decade", selected: "1990s")
    expect(page).to have_select("Sort by", options: [ "Best match", "Name", "Newest release", "Oldest release", "Recently added" ])
  end

  it "drops matching titles down beneath the search box as you type" do
    render_inline(described_class.new(filters: {}.with_indifferent_access, options: options))
    expect(page).to have_css(%([data-controller="title-search"][data-title-search-url-value="/title_searches"] input#title-filters-q))
    expect(page).to have_css("turbo-frame#title_search_results[target='_top']", visible: :all)
  end

  it "folds the selects behind a button on phones, unless one is in use" do
    render_inline(described_class.new(filters: { "q" => "ultima" }.with_indifferent_access, options: options))
    expect(page).to have_css("button[aria-controls='title-filters-selects'][aria-expanded='false'] + #title-filters-selects")

    render_inline(described_class.new(filters: { "decade" => "1990" }.with_indifferent_access, options: options))
    expect(page).to have_css("button[aria-controls='title-filters-selects'][aria-expanded='true']")
  end
end
