require "rails_helper"

RSpec.describe "Favicons", type: :request do
  ICON_TAGS = [
    %(<link rel="icon" href="/favicon.ico" sizes="32x32">),
    %(<link rel="icon" href="/icon.svg" type="image/svg+xml">),
    %(<link rel="apple-touch-icon" href="/apple-touch-icon.png">)
  ].freeze

  it "links the archive icon on public pages" do
    get titles_path
    ICON_TAGS.each { |tag| expect(response.body).to include(tag) }
  end

  it "links the archive icon on admin pages" do
    sign_in_as create(:user, :superadmin)
    get admin_root_path
    ICON_TAGS.each { |tag| expect(response.body).to include(tag) }
  end

  it "ships every icon file it links" do
    %w[favicon.ico icon.svg icon.png icon-maskable.png apple-touch-icon.png].each do |file|
      expect(Rails.public_path.join(file)).to exist
    end
  end
end
