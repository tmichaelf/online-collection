require "rails_helper"

RSpec.describe "robots.txt", type: :request do
  let(:disallowed) do
    Rails.public_path.join("robots.txt").read.lines.filter_map { |line| line[/\ADisallow:\s*(\S+)/, 1] }
  end

  def blocked?(path) = disallowed.any? { |prefix| path.start_with?(prefix) }

  it "welcomes every crawler" do
    expect(Rails.public_path.join("robots.txt").read).to match(/^User-agent: \*$/).and match(%r{^Allow: /$})
  end

  it "leaves the public archive open to crawlers" do
    title = create(:title)
    public_paths = [
      root_path, titles_path, title_path(title), collector_path("someone"), collector_wantlist_path("someone"),
      collector_magazines_path("someone"), collector_computers_path("someone"), history_time_publications_path,
      "/rails/active_storage/blobs/redirect/abc/front.jpg"
    ]
    public_paths.each { |path| expect(blocked?(path)).to be(false), "expected #{path} to be crawlable" }
  end

  it "keeps admin, account, export and typeahead paths out" do
    private_paths = [
      "/admin", "/admin/titles", new_user_session_path, new_user_registration_path, edit_user_registration_path,
      "/users/auth/steam", export_path("titles", format: :csv), title_searches_path, rails_health_check_path
    ]
    private_paths.each { |path| expect(blocked?(path)).to be(true), "expected #{path} to be disallowed" }
  end
end
