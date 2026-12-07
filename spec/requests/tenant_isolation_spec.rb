require "rails_helper"

# Each collector's copies and notes are theirs alone to change, the public archive stays open to
# visitors, and only superadmins reach the admin area. These specs walk every route that changes
# data and try it as the wrong person.
RSpec.describe "Tenant isolation", type: :request do
  let(:title) { create(:title) }
  let(:alice) { create(:user, username: "alice", email: "alice@example.com") }
  let(:bob) { create(:user, username: "bob", email: "bob@example.com") }
  let!(:bobs_copy) { create(:collection_item, user: bob, title: title, condition: "sealed", notes: "<div>Bob's thoughts</div>") }

  describe "a collector's copies" do
    before { sign_in alice }

    it "can't update another collector's copy, even by naming it" do
      patch title_collection_item_path(title), params: { collection_item: { condition: "box_only", notes: "<div>Hijacked</div>" } }

      expect(response).to have_http_status(:not_found)
      expect(bobs_copy.reload).to be_sealed
      expect(bobs_copy.notes.to_plain_text).to eq("Bob's thoughts")
    end

    it "can't remove another collector's copy" do
      expect { delete title_collection_item_path(title) }.not_to change(CollectionItem, :count)
      expect(response).to have_http_status(:not_found)
    end

    it "ignores a user_id sent with a new copy" do
      post title_collection_item_path(title), params: { collection_item: { condition: "complete", user_id: bob.id } }

      expect(alice.collection_items.where(title: title)).to exist
      expect(bob.collection_items.count).to eq(1)
    end

    it "ignores a user_id or title_id sent with a change" do
      other_title = create(:title)
      alices_copy = create(:collection_item, user: alice, title: title, condition: "complete")

      patch title_collection_item_path(title), params: { collection_item: { condition: "incomplete", user_id: bob.id, title_id: other_title.id } }

      expect(alices_copy.reload).to have_attributes(user_id: alice.id, title_id: title.id, condition: "incomplete")
    end

    it "only ever loads the signed-in collector's own copy into the editor" do
      get polymorphic_path(title)

      expect(response.body).to include("Add to my collection")
      editor = Nokogiri::HTML(response.body).at_css("#my-copy")
      expect(editor.to_html).not_to include("Bob's thoughts")
      expect(editor.at_css("select option[selected]")&.text).not_to eq("Sealed")
    end
  end

  describe "a collector's wantlist" do
    let!(:bobs_want) { create(:want, user: bob, title: create(:title)) }

    before { sign_in alice }

    it "can't take a title off another collector's wantlist" do
      expect { delete title_want_path(bobs_want.title) }.not_to change(Want, :count)
      expect(response).to have_http_status(:not_found)
    end

    it "only adds to the signed-in collector's own wantlist" do
      post title_want_path(title), params: { user_id: bob.id, want: { user_id: bob.id } }

      expect(alice.wants.where(title: title)).to exist
      expect(bob.wants.reload).to eq([ bobs_want ])
    end
  end

  describe "a collector's magazines" do
    let(:issue) { create(:history_time_issue) }
    let!(:bobs_issue) { create(:history_time_copy, user: bob, issue: issue) }

    before { sign_in alice }

    it "can't take an issue off another collector's magazines" do
      expect { delete history_time_publication_issue_copy_path(issue.publication, issue) }.not_to change(HistoryTime::Copy, :count)
      expect(response).to have_http_status(:not_found)
    end

    it "only adds to the signed-in collector's own magazines" do
      other_issue = create(:history_time_issue)
      post history_time_publication_issue_copy_path(other_issue.publication, other_issue), params: { user_id: bob.id, copy: { user_id: bob.id } }

      expect(alice.history_time_copies.where(issue: other_issue)).to exist
      expect(bob.history_time_copies.reload).to eq([ bobs_issue ])
    end

    it "only offers toggles on the signed-in collector's own tracker" do
      create(:history_time_issue, publication: issue.publication)
      get collector_magazines_path(bob)

      expect(response.body).not_to include(history_time_publication_issue_copy_path(issue.publication, issue))
      expect(response.body).to include("bob owns 1 of 2 issues.")
    end
  end

  describe "a collector's computers" do
    let!(:bobs_computer) { create(:computer, user: bob, name: "Bob's 486", cpu: "486DX2") }

    before { sign_in alice }

    it "can't open the add form for another collector" do
      get new_collector_computer_path(bob)
      expect(response).to have_http_status(:not_found)
    end

    it "can't open the edit form for another collector's computer" do
      get edit_collector_computer_path(bob, bobs_computer)
      expect(response).to have_http_status(:not_found)
    end

    it "can't add a computer to another collector's collection" do
      expect { post collector_computers_path(bob), params: { computer: { name: "Planted" } } }.not_to change(Computer, :count)
      expect(response).to have_http_status(:not_found)
    end

    it "can't change another collector's computer" do
      patch collector_computer_path(bob, bobs_computer), params: { computer: { cpu: "Hijacked" } }
      expect(response).to have_http_status(:not_found)
      expect(bobs_computer.reload.cpu).to eq("486DX2")
    end

    it "can't remove another collector's computer" do
      expect { delete collector_computer_path(bob, bobs_computer) }.not_to change(Computer, :count)
      expect(response).to have_http_status(:not_found)
    end

    it "can't change another collector's computer through their own collection" do
      patch collector_computer_path(alice, bobs_computer), params: { computer: { cpu: "Hijacked" } }
      expect(response).to have_http_status(:not_found)
      expect(bobs_computer.reload.cpu).to eq("486DX2")
    end

    it "can't remove another collector's computer through their own collection" do
      expect { delete collector_computer_path(alice, bobs_computer) }.not_to change(Computer, :count)
      expect(response).to have_http_status(:not_found)
    end

    it "ignores a user_id sent with a computer" do
      post collector_computers_path(alice), params: { computer: { name: "Mine", user_id: bob.id } }
      expect(alice.computers.pluck(:name)).to eq([ "Mine" ])

      computer = alice.computers.first
      patch collector_computer_path(alice, computer), params: { computer: { user_id: bob.id } }
      expect(computer.reload.user).to eq(alice)
      expect(bob.computers).to eq([ bobs_computer ])
    end
  end

  describe "visitors" do
    it "can browse the public archive without an account" do
      computer = create(:computer, user: bob)
      [ root_path, titles_path, polymorphic_path(title), collector_path(bob), collector_wantlist_path(bob),
        collector_computers_path(bob), collector_computer_path(bob, computer), collector_magazines_path(bob) ].each do |path|
        get path
        expect(response).to have_http_status(:ok), "expected #{path} to be public"
      end
    end

    it "can read collectors' notes but get no editor" do
      get polymorphic_path(title)
      expect(response.body).to include("Bob's thoughts")
      expect(response.body).not_to include("my-copy")
    end

    it "must sign in to change anything" do
      post title_collection_item_path(title), params: { collection_item: { condition: "complete" } }
      expect(response).to redirect_to(new_user_session_path)

      patch title_collection_item_path(title), params: { collection_item: { condition: "box_only" } }
      expect(response).to redirect_to(new_user_session_path)

      delete title_collection_item_path(title)
      expect(response).to redirect_to(new_user_session_path)

      expect(bobs_copy.reload).to be_sealed

      post title_want_path(title)
      expect(response).to redirect_to(new_user_session_path)

      delete title_want_path(title)
      expect(response).to redirect_to(new_user_session_path)

      issue = create(:history_time_issue)
      post history_time_publication_issue_copy_path(issue.publication, issue)
      expect(response).to redirect_to(new_user_session_path)

      delete history_time_publication_issue_copy_path(issue.publication, issue)
      expect(response).to redirect_to(new_user_session_path)
      expect(HistoryTime::Copy.count).to eq(0)

      computer = create(:computer, user: bob, cpu: "486DX2")
      [ [ :get, new_collector_computer_path(bob) ], [ :post, collector_computers_path(bob) ], [ :get, edit_collector_computer_path(bob, computer) ],
        [ :patch, collector_computer_path(bob, computer) ], [ :delete, collector_computer_path(bob, computer) ] ].each do |verb, path|
        send(verb, path, params: { computer: { name: "Visitor", cpu: "Hijacked" } })
        expect(response).to redirect_to(new_user_session_path), "#{verb} #{path}"
      end
      expect(computer.reload.cpu).to eq("486DX2")
      expect(Computer.count).to eq(1)
    end

    it "never sees collectors' email addresses on public pages" do
      [ root_path, titles_path, polymorphic_path(title), collector_path(bob), collector_wantlist_path(bob), collector_magazines_path(bob) ].each do |path|
        get path
        expect(response.body).not_to include(bob.email)
      end
    end
  end

  describe "admin notes" do
    before { title.update!(admin_notes: "<div>Rescan the bottom</div>") }

    it "are hidden from visitors" do
      get polymorphic_path(title)
      expect(response.body).not_to include("Rescan the bottom")
    end

    it "are hidden from collectors" do
      sign_in alice
      get polymorphic_path(title)
      expect(response.body).not_to include("Rescan the bottom")
    end

    it "are shown to superadmins" do
      sign_in create(:user, :superadmin)
      get polymorphic_path(title)
      expect(response.body).to include("Rescan the bottom")
    end
  end

  describe "the admin area" do
    let!(:bobs_computer) { create(:computer, user: bob) }
    let(:admin_requests) do
      [
        [ :get, admin_root_path ],
        [ :get, admin_titles_path ],
        [ :get, new_admin_title_path ],
        [ :post, admin_titles_path, { title: { name: "Sneaky" } } ],
        [ :get, edit_admin_title_path(title) ],
        [ :patch, admin_title_path(title), { title: { name: "Renamed" } } ],
        [ :delete, admin_title_path(title) ],
        [ :get, admin_title_metadata_refresh_path(title) ],
        [ :post, admin_title_metadata_refresh_path(title), { game_id: "igdb:1" } ],
        [ :delete, admin_title_face_path(title, "front") ],
        [ :get, admin_users_path ],
        [ :get, edit_admin_user_path(bob) ],
        [ :patch, admin_user_path(bob), { user: { superadmin: "1", email: "taken@example.com" } } ],
        [ :delete, admin_user_path(bob) ],
        [ :get, admin_computers_path ],
        [ :delete, admin_computer_path(bobs_computer) ],
        [ :get, admin_game_lookups_path(q: "ultima") ],
        [ :get, admin_game_lookup_path("igdb:1") ],
        [ :get, admin_title_searches_path(q: "big"), {}, { "Turbo-Frame" => "title-search-results" } ]
      ]
    end

    def run_admin_requests
      admin_requests.each do |verb, path, params = {}, headers = {}|
        send(verb, path, params: params, headers: headers)
        yield verb, path
      end
    end

    it "sends visitors to sign in" do
      run_admin_requests { |verb, path| expect(response).to redirect_to(new_user_session_path), "#{verb} #{path}" }
    end

    it "turns collectors away" do
      sign_in alice
      run_admin_requests { |verb, path| expect(response).to redirect_to(root_path), "#{verb} #{path}" }
    end

    it "leaves the data untouched when a collector tries" do
      sign_in alice
      expect { run_admin_requests { } }.not_to change { [ Title.count, User.count, CollectionItem.count, Computer.count ] }

      expect(title.reload.name).not_to eq("Renamed")
      expect(bob.reload).to have_attributes(superadmin: false, email: "bob@example.com")
    end
  end

  describe "account settings" do
    before { sign_in alice }

    it "only change the signed-in account" do
      patch user_registration_path, params: { user: { username: "alice2", current_password: "password123" } }

      expect(alice.reload.username).to eq("alice2")
      expect(bob.reload.username).to eq("bob")
    end

    it "can't make anyone a superadmin" do
      patch user_registration_path, params: { user: { superadmin: "1", current_password: "password123" } }
      expect(alice.reload).not_to be_superadmin
    end

    it "deletes only the signed-in collector's account, copies, wants and magazines" do
      create(:collection_item, user: alice, title: title)
      create(:want, user: alice)
      bobs_want = create(:want, user: bob)
      create(:history_time_copy, user: alice)
      bobs_magazine = create(:history_time_copy, user: bob)

      expect { delete user_registration_path }.to change(User, :count).by(-1).and change(CollectionItem, :count).by(-1)
        .and change(Want, :count).by(-1).and change(HistoryTime::Copy, :count).by(-1)
      expect(Want.exists?(bobs_want.id)).to be(true)
      expect(HistoryTime::Copy.exists?(bobs_magazine.id)).to be(true)
      expect(User.exists?(alice.id)).to be(false)
      expect(bobs_copy.reload).to be_persisted
    end
  end

  describe "direct uploads" do
    def direct_upload(content_type:, byte_size:, filename: "upload")
      post rails_direct_uploads_path, as: :json, params: {
        blob: { filename: filename, byte_size: byte_size, checksum: Digest::MD5.base64digest("x"), content_type: content_type }
      }
    end

    it "are closed to visitors" do
      expect { direct_upload(content_type: "image/png", byte_size: 1_000) }.not_to change(ActiveStorage::Blob, :count)
      expect(response).to have_http_status(:unauthorized)
    end

    it "let collectors attach pictures to their notes" do
      sign_in alice
      expect { direct_upload(content_type: "image/png", byte_size: 1_000, filename: "box.png") }.to change(ActiveStorage::Blob, :count).by(1)
      expect(response).to have_http_status(:ok)
    end

    it "turn away other files and large pictures from collectors" do
      sign_in alice
      expect {
        direct_upload(content_type: "application/zip", byte_size: 1_000)
        expect(response).to have_http_status(:unprocessable_content)
        direct_upload(content_type: "image/png", byte_size: 50.megabytes)
        expect(response).to have_http_status(:unprocessable_content)
      }.not_to change(ActiveStorage::Blob, :count)
    end

    it "let superadmins upload large box scans" do
      sign_in create(:user, :superadmin)
      expect { direct_upload(content_type: "image/tiff", byte_size: 300.megabytes, filename: "front.tif") }.to change(ActiveStorage::Blob, :count).by(1)
    end
  end
end
