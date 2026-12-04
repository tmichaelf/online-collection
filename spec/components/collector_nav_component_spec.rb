require "rails_helper"

RSpec.describe CollectorNavComponent, type: :component do
  it "links the collection and wantlist with their counts and marks the current one" do
    collector = create(:user, username: "michael")
    create_list(:collection_item, 2, user: collector)
    create(:want, user: collector)

    render_inline(described_class.new(collector: collector, current: :wantlist))

    expect(page).to have_link("Collection 2", href: "/collectors/michael")
    expect(page).to have_css("a[href='/collectors/michael/wantlist'][aria-current='page']", text: "Wantlist 1")
  end
end
