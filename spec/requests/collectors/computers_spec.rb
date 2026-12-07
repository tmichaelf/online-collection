require "rails_helper"

RSpec.describe "Collectors' computers", type: :request do
  let(:collector) { create(:user, username: "michael") }
  let!(:computer) { create(:computer, :with_hardware, user: collector, name: "Packard Bell Legend 300", notes: "<div>The family machine.</div>") }

  describe "browsing" do
    it "lists a collector's computers for anyone" do
      create(:computer, user: create(:user), name: "Someone else's Amiga")

      get collector_computers_path(collector)

      expect(response).to have_http_status(:ok)
      expect(response.body).to include("Packard Bell Legend 300")
      expect(response.body).not_to include("Someone else&#39;s Amiga")
      expect(response.body).not_to include("Add a computer")
    end

    it "shows a computer's page with its hardware and notes" do
      get collector_computer_path(collector, computer)

      expect(response).to have_http_status(:ok)
      page = Nokogiri::HTML(response.body)
      expect(page.at_css("h1").text).to eq("Packard Bell Legend 300")
      expect(page.css(".computer-hardware__label").map(&:text)).to eq([ "Processor", "Memory", "Graphics", "Sound", "Drives", "Operating system" ])
      expect(page.css(".computer-hardware__list li").map(&:text)).to eq([ "3.5\" 1.44 MB floppy", "Mitsumi 2× CD-ROM" ])
      expect(response.body).to include("The family machine.")
      expect(page.at_css(".computer-detail__edit")).to be_nil
    end

    it "won't show a computer under the wrong collector" do
      get collector_computer_path(create(:user), computer)
      expect(response).to have_http_status(:not_found)
    end
  end

  context "as the collector" do
    before { sign_in collector }

    it "offers to add and edit" do
      get collector_computers_path(collector)
      expect(response.body).to include("Add a computer")

      get collector_computer_path(collector, computer)
      expect(response.body).to include(edit_collector_computer_path(collector, computer))
    end

    it "adds a computer with its hardware and photo" do
      get new_collector_computer_path(collector)
      expect(response).to have_http_status(:ok)

      expect {
        post collector_computers_path(collector), params: { computer: {
          name: "Gateway 2000 P5-90", manufacturer: "Gateway 2000", release_year: 1995, form_factor: "tower", status: "needs_repair",
          cpu: "Intel Pentium 90", expansion_cards: "Sound Blaster AWE32\nSTB Velocity 128",
          photo: fixture_file_upload("front.png", "image/png"), notes: "<div>Cow spots.</div>"
        } }
      }.to change { collector.computers.count }.by(1)

      added = collector.computers.find_by!(name: "Gateway 2000 P5-90")
      expect(added).to have_attributes(form_factor: "tower", status: "needs_repair", cpu: "Intel Pentium 90")
      expect(added.photo).to be_attached
      expect(added.notes.to_plain_text).to eq("Cow spots.")
      expect(response).to redirect_to(collector_computer_path(collector, added))
    end

    it "shows what's wrong when a computer can't be saved" do
      post collector_computers_path(collector), params: { computer: { name: "", release_year: 1900 } }

      expect(response).to have_http_status(:unprocessable_content)
      expect(response.body).to include("Name can&#39;t be blank")
    end

    it "edits a computer" do
      get edit_collector_computer_path(collector, computer)
      expect(response).to have_http_status(:ok)

      patch collector_computer_path(collector, computer), params: { computer: { memory: "32 MB", status: "partly_working" } }

      expect(computer.reload).to have_attributes(memory: "32 MB", status: "partly_working")
      expect(response).to redirect_to(collector_computer_path(collector, computer))
    end

    it "removes a computer" do
      expect { delete collector_computer_path(collector, computer) }.to change(Computer, :count).by(-1)
      expect(response).to redirect_to(collector_computers_path(collector))
      expect(response).to have_http_status(:see_other)
    end
  end

  context "as a superadmin" do
    before { sign_in create(:user, :superadmin) }

    it "can edit and remove any collector's computer" do
      get edit_collector_computer_path(collector, computer)
      expect(response).to have_http_status(:ok)

      patch collector_computer_path(collector, computer), params: { computer: { name: "Legend 300 (fixed name)" } }
      expect(computer.reload.name).to eq("Legend 300 (fixed name)")

      expect { delete collector_computer_path(collector, computer) }.to change(Computer, :count).by(-1)
    end

    it "lists every computer in the admin area" do
      create(:computer, user: create(:user, username: "zoe"), name: "Commodore Amiga 1200")

      get admin_computers_path

      expect(response).to have_http_status(:ok)
      expect(response.body).to include("Packard Bell Legend 300", "Commodore Amiga 1200", "zoe")
    end

    it "deletes a computer from the admin area" do
      expect { delete admin_computer_path(computer) }.to change(Computer, :count).by(-1)
      expect(response).to redirect_to(admin_computers_path)
    end
  end
end
