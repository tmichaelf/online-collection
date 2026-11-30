require "rails_helper"

RSpec.describe Admin::TitleSearchComponent, type: :component do
  it "renders a search form that loads matches into a Turbo Frame" do
    render_inline(described_class.new)

    expect(page).to have_css("form[role=search][action='/admin/title_searches'][method=get][data-turbo=true][data-turbo-frame=title_search_results]")
    expect(page).to have_field("Find a title", type: "search")
    expect(page).to have_css("turbo-frame#title_search_results[target=_top]", visible: :all)
  end
end
