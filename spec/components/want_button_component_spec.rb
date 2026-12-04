require "rails_helper"

RSpec.describe WantButtonComponent, type: :component do
  let(:title) { create(:title, name: "Darklands") }

  it "offers to want a title" do
    render_inline(described_class.new(title: title, wanted: false))

    expect(page).to have_css("form[action='/titles/#{title.id}/want'][method='post']")
    expect(page).not_to have_css("input[name='_method']", visible: false)
    expect(page).to have_css("button.want-button[aria-label='Add Darklands to my wantlist']", text: "Want")
  end

  it "offers to take a wanted title off the wantlist" do
    render_inline(described_class.new(title: title, wanted: true))

    expect(page).to have_css("input[name='_method'][value='delete']", visible: false)
    expect(page).to have_css("button.want-button--wanted", text: "On wantlist")
    expect(page).to have_css("button[aria-label='Remove Darklands from my wantlist']")
  end

  it "just says Remove on the wantlist page" do
    render_inline(described_class.new(title: title, wanted: true, removing: true))

    expect(page).to have_css("button.want-button--remove[aria-label='Remove Darklands from my wantlist']", exact_text: "Remove")
    expect(page).to have_css("input[name='_method'][value='delete']", visible: false)
  end
end
