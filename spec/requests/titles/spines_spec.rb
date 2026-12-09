require "rails_helper"

RSpec.describe "Spine wall", type: :request do
  def photo(name = "side.png")
    Rack::Test::UploadedFile.new(file_fixture(name), "image/png")
  end

  it "shows every title with a left side photo, by name, and counts the rest" do
    create(:title, name: "Wing Commander", left_image: photo)
    create(:title, name: "Ultima VII", left_image: photo)
    create(:title, name: "Darklands", front_image: photo("front.png"))

    get titles_spines_path

    expect(response).to have_http_status(:ok)
    expect(response.body.scan(/alt="([^"]+)"/).flatten & [ "Ultima VII", "Wing Commander" ]).to eq([ "Ultima VII", "Wing Commander" ])
    expect(response.body).not_to include('alt="Darklands"')
    expect(response.body).to include("2 spines")
    expect(response.body).to include("1 title still needs its left side photographed")
  end

  it "leaves off titles the Settings page hides from visitors" do
    Setting.instance.update!(title_visibility: "fully_photographed")
    create(:title, name: "Ultima VII", left_image: photo)

    get titles_spines_path
    expect(response.body).not_to include('alt="Ultima VII"')

    sign_in create(:user, :superadmin)
    get titles_spines_path
    expect(response.body).to include('alt="Ultima VII"')
    expect(response.body).to include("spine-wall__spine--hidden")
  end

  it "is linked from the title index" do
    get titles_path
    expect(response.body).to include(%(href="#{titles_spines_path}"))
  end
end
