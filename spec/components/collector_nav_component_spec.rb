require "rails_helper"

RSpec.describe CollectorNavComponent, type: :component do
  it "links the collection, wantlist, magazines and computers with their counts and marks the current one" do
    collector = create(:user, username: "michael")
    create_list(:collection_item, 2, user: collector)
    create(:want, user: collector)
    create_list(:computer, 3, user: collector)
    create_list(:history_time_copy, 3, user: collector)

    render_inline(described_class.new(collector: collector, current: :wantlist))

    expect(page).to have_link("Collection 2", href: "/collectors/michael")
    expect(page).to have_css("a[href='/collectors/michael/wantlist'][aria-current='page']", text: "Wantlist 1")
    expect(page).to have_link("Magazines 3", href: "/collectors/michael/magazines")
    expect(page).to have_link("Computers 3", href: "/collectors/michael/computers")
  end
end
