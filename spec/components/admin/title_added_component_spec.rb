require "rails_helper"

RSpec.describe Admin::TitleAddedComponent, type: :component do
  it "confirms the title and offers the next one" do
    title = create(:title, name: "Ultima VII")
    render_inline(described_class.new(title: title))

    expect(page).to have_css(".title-added h2", text: "Ultima VII is in the archive")
    expect(page).to have_link("Add another title", href: "/admin/titles/new")
    expect(page).to have_link("View public page", href: Rails.application.routes.url_helpers.title_path(title))
  end
end
