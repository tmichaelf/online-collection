require "rails_helper"

RSpec.describe "Admin titles", type: :request do
  let(:admin) { create(:user, :superadmin) }
  let(:front) { fixture_file_upload("front.png", "image/png") }

  it "is closed to collectors who aren't superadmins" do
    sign_in create(:user)
    get admin_titles_path
    expect(response).to redirect_to(root_path)

    get edit_admin_title_path(create(:title))
    expect(response).to redirect_to(root_path)

    post admin_titles_path, params: { title: { name: "Sneaky" } }
    expect(Title.exists?(name: "Sneaky")).to be(false)
  end

  context "as a superadmin" do
    before { sign_in admin }

    it "shows the edit page with the bulk photo upload" do
      title = create(:title, name: "Wing Commander", front_image: front)
      get edit_admin_title_path(title)
      expect(response).to have_http_status(:ok)
      expect(response.body).to include("Wing Commander", "Add photos in bulk", %(data-face="front"))
    end

    it "lists titles with how many photos each has" do
      create(:title, name: "Wing Commander", front_image: front)
      get admin_titles_path
      expect(response.body).to include("Wing Commander")
      expect(response.body).to include("1 of 6")
      expect(response.body).to include(%(data-method="delete" href="/admin/titles/#{Title.last.to_param}"))
    end

    it "lists only the titles with a to-do item" do
      create(:title, name: "Wing Commander", front_image: front)
      create(:title, name: "Ultima VII", genre: nil)

      get admin_titles_path(q: { needing: "photos" })
      expect(response.body).to include("Missing box photos")
      expect(response.body).to include("missing back, top, bottom, left side, and right side")

      get admin_titles_path(q: { needing: "genre" })
      expect(response.body).to include("Ultima VII")
      expect(response.body).not_to include("Wing Commander")
      expect(response.body).to include("Show all titles")
    end

    it "saves rich text admin notes and shows them in the list" do
      title = create(:title, name: "Wing Commander")

      patch admin_title_path(title), params: { title: { admin_notes: "<div><strong>Rescan bottom</strong>, this needs metadata</div>" } }
      expect(response).to redirect_to(edit_admin_title_path(title))
      expect(title.reload.admin_notes.body.to_html).to include("<strong>Rescan bottom</strong>")

      get edit_admin_title_path(title)
      page = Nokogiri::HTML(response.body)
      notes = page.at_css("aside.admin-sidebar #admin-notes")
      expect(notes).to be_present
      expect(notes.at_css("trix-editor")).to be_present
      expect(notes.at_css("input[type=hidden][name='title[admin_notes]']")["form"]).to eq("title-form")
      expect(page.at_css("form#title-form [name='title[admin_notes]']")).to be_nil

      get admin_titles_path
      expect(response.body).to include("Rescan bottom, this needs metadata")
    end

    it "creates a title with box photos" do
      expect {
        post admin_titles_path, params: { title: { name: "Ultima VII", release_year: 1992, front_image: front, left_image: fixture_file_upload("side.png", "image/png") } }
      }.to change(Title, :count).by(1)

      title = Title.last
      expect(response).to redirect_to(edit_admin_title_path(title))
      expect(title.attached_faces).to eq(%w[ front left ])
    end

    it "offers to add another title straight after one is created" do
      post admin_titles_path, params: { title: { name: "Ultima VII" } }
      follow_redirect!
      expect(response.body).to include("Ultima VII is in the archive")
      expect(response.body).to include(%(href="#{new_admin_title_path}"))

      get edit_admin_title_path(Title.last)
      expect(response.body).not_to include("is in the archive")
      expect(response.body).to match(%r{value="Update Title".*?<a[^>]*href="#{new_admin_title_path}"[^>]*>Add another title</a>}m)
    end

    it "queues the image variants for processing in the background" do
      expect {
        post admin_titles_path, params: { title: { name: "Ultima VII", front_image: front } }
      }.to have_enqueued_job(ActiveStorage::TransformJob).at_least(:once)
    end

    it "shows errors when the title can't be saved" do
      post admin_titles_path, params: { title: { name: "", back_image: fixture_file_upload("notes.txt", "text/plain") } }
      expect(response).to have_http_status(:unprocessable_content)
      expect(response.body).to include("Name can&#39;t be blank")
      expect(response.body).to include("must be a JPEG, PNG, WebP or TIFF image")
    end

    it "makes a title an expansion of a base game and lists it as one" do
      ultima = create(:title, name: "Ultima VII")
      forge = create(:title, name: "The Forge of Virtue")

      get edit_admin_title_path(forge)
      expect(response.body).to include("Expansion for", %(<option value="#{ultima.id}">Ultima VII</option>))

      patch admin_title_path(forge), params: { title: { base_title_id: ultima.id } }
      expect(forge.reload.base_title).to eq(ultima)

      get admin_titles_path
      expect(response.body).to include(">The Forge of Virtue</a>", "Expansion for Ultima VII")

      get edit_admin_title_path(ultima)
      expect(response.body).to include("This is a base game with 1 expansion", %(href="#{edit_admin_title_path(forge)}"))
    end

    it "updates details and adds photos without removing existing ones" do
      title = create(:title, front_image: front)
      patch admin_title_path(title), params: { title: { genre: "Adventure", back_image: fixture_file_upload("front.png", "image/png") } }

      expect(title.reload.genre).to eq("Adventure")
      expect(title.attached_faces).to eq(%w[ front back ])
    end

    it "saves hand-typed market values and shows them on the title page" do
      title = create(:title, name: "Ultima VII")
      get edit_admin_title_path(title)
      expect(response.body).to include("Market value", "Complete in box ($)")

      patch admin_title_path(title), params: { title: { prices_attributes: {
        "0" => { condition: "complete", amount: "65", url: "https://www.ebay.com/itm/123" },
        "1" => { condition: "sealed", amount: "" }
      } } }
      expect(response).to redirect_to(edit_admin_title_path(title))
      expect(title.prices.sole).to have_attributes(source: "manual", condition: "complete", amount_cents: 6500)

      get polymorphic_path(title)
      expect(response.body).to include("Market value", "Archive estimate", "$65")
    end

    it "refreshes a title's prices from its edit page" do
      with_scrappa_key
      title = create(:title, name: "Ultima VII", pricecharting_id: "pc-games/ultima-vii")
      stub_scrappa("/pricecharting/product", { product: { prices: { cib: { amount: 70, currency: "USD" } } } })
      stub_scrappa("/mercari/search", { items: [] })

      get edit_admin_title_path(title)
      expect(response.body).to include("Refresh prices now", "https://www.pricecharting.com/game/pc-games/ultima-vii")
      expect(Nokogiri::HTML(response.body).at_css("form#price-refresh-form")["action"]).to eq(admin_title_price_refresh_path(title))

      post admin_title_price_refresh_path(title)
      expect(response).to redirect_to(edit_admin_title_path(title, anchor: "title-market-value"))
      expect(flash[:notice]).to eq("PriceCharting: prices updated and Mercari sales: no recent prices for this game")
      expect(title.prices.sole).to have_attributes(source: "pricecharting", amount_cents: 7000)
    end

    it "sends a title PriceCharting can't place to Find on PriceCharting, and links the game picked there" do
      with_scrappa_key
      title = create(:title, name: "Ultima VII")
      stub_scrappa("/pricecharting/search", { items: [
        { id: "pc-games/ultima-vii-the-black-gate", name: "Ultima VII The Black Gate" },
        { id: "pc-games/ultima-vii-part-two-serpent-isle", name: "Ultima VII Part Two Serpent Isle" }
      ] })
      stub_scrappa("/mercari/search", { items: [] })
      stub_scrappa("/pricecharting/product", { product: { prices: { cib: { amount: 80, currency: "USD" } } } }, query: { "id" => "pc-games/ultima-vii-the-black-gate" })

      post admin_title_price_refresh_path(title)
      expect(response).to redirect_to(admin_title_pricecharting_link_path(title))
      expect(flash[:alert]).to include("PriceCharting: no game close enough")

      get admin_title_pricecharting_link_path(title)
      expect(response.body).to include("Search PriceCharting", "2 PC games for", "Ultima VII The Black Gate", "Ultima VII Part Two Serpent Isle")

      post admin_title_pricecharting_link_path(title), params: { pricecharting_id: "pc-games/ultima-vii-the-black-gate" }
      expect(response).to redirect_to(edit_admin_title_path(title, anchor: "title-market-value"))
      expect(title.reload.pricecharting_id).to eq("pc-games/ultima-vii-the-black-gate")
      expect(title.prices.sole).to have_attributes(source: "pricecharting", amount_cents: 8000)

      post admin_title_pricecharting_link_path(title), params: { pricecharting_id: "" }
      expect(title.reload.pricecharting_id).to be_nil
      expect(title.prices).to be_empty
    end

    it "lists titles not yet linked to PriceCharting" do
      create(:title, name: "Ultima VII")
      create(:title, name: "Doom", pricecharting_id: "pc-games/doom")

      get admin_titles_path(q: { needing: "pricecharting" })
      expect(response.body).to include("Ultima VII", "Find on PriceCharting")
      expect(response.body).not_to include("Doom")
    end

    it "adds photos of the inside of the front cover" do
      title = create(:title, front_image: front)
      patch admin_title_path(title), params: { title: { inner_left_image: fixture_file_upload("front.png", "image/png"), inner_right_image: fixture_file_upload("front.png", "image/png") } }

      expect(title.reload.attached_faces).to eq(%w[ front inner_left inner_right ])
      get admin_titles_path
      expect(response.body).to include("1 of 6")
    end

    it "offers uploads for the inside of the front cover" do
      get edit_admin_title_path(create(:title))
      expect(response.body).to include(%(aria-controls="title-side-cover"), "opens like a book")
      expect(response.body).to include('name="title[inner_left_image]"', 'name="title[inner_right_image]"')
    end

    it "adds photos of the inside of a flip-up cover" do
      title = create(:title, front_image: front)
      get edit_admin_title_path(title)
      expect(response.body).to include(%(aria-controls="title-flip-up-cover"), 'name="title[inner_top_image]"', 'name="title[inner_bottom_image]"')

      patch admin_title_path(title), params: { title: { inner_top_image: fixture_file_upload("front.png", "image/png"), inner_bottom_image: fixture_file_upload("front.png", "image/png") } }
      expect(title.reload.flip_cover).to eq(:up)
    end

    it "removes a photo of the inside of the cover" do
      title = create(:title, inner_left_image: front)
      delete admin_title_face_path(title, "inner_left")

      expect(response).to redirect_to(edit_admin_title_path(title))
      expect(flash[:notice]).to eq("Removed the inner left photo.")
      perform_enqueued_jobs
      expect(title.reload.inner_left_image).not_to be_attached
    end

    it "removes a single photo" do
      title = create(:title, front_image: front)
      delete admin_title_face_path(title, "front")

      expect(response).to redirect_to(edit_admin_title_path(title))
      perform_enqueued_jobs
      expect(title.reload.front_image).not_to be_attached
    end

    it "returns not found for an unknown face" do
      title = create(:title)
      delete admin_title_face_path(title, "inside")
      expect(response).to have_http_status(:not_found)
    end

    it "deletes a title that nobody collects" do
      title = create(:title)
      expect { delete admin_title_path(title) }.to change(Title, :count).by(-1)
    end

    it "keeps a title that is in someone's collection" do
      item = create(:collection_item)
      expect { delete admin_title_path(item.title) }.not_to change(Title, :count)
      expect(flash[:alert]).to be_present
    end
  end
end
