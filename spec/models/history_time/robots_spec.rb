require "rails_helper"

RSpec.describe HistoryTime::Robots do
  let(:robots) do
    described_class.new(<<~TXT, user_agent_token: "BigBoxArchive")
      User-agent: *
      Content-Signal: search=yes
      Allow: /

      User-agent: CCBot
      Disallow: /

      User-agent: *
      Disallow: /admin
      Disallow: /collections/*sort_by*
      Allow: /account/login
      Disallow: /account
      Disallow: /*?*oseid=*
    TXT
  end

  it "follows the rules for every crawler, merging their groups" do
    expect(robots.allowed?("/products.json?limit=250&page=1")).to be(true)
    expect(robots.allowed?("/admin/products")).to be(false)
    expect(robots.allowed?("/collections/ancient?sort_by=price")).to be(false)
    expect(robots.allowed?("/?oseid=1")).to be(false)
  end

  it "lets the most specific rule win" do
    expect(robots.allowed?("/account/login")).to be(true)
    expect(robots.allowed?("/account/orders")).to be(false)
  end

  it "follows a group naming this crawler instead of the * rules" do
    named = described_class.new("User-agent: *\nAllow: /\n\nUser-agent: BigBoxArchive\nDisallow: /products\n", user_agent_token: "BigBoxArchive")
    expect(named.allowed?("/products.json")).to be(false)
  end

  it "allows everything without a robots.txt" do
    expect(described_class.allow_all.allowed?("/anything")).to be(true)
  end

  it "supports $ to anchor the end of a path" do
    anchored = described_class.new("User-agent: *\nDisallow: /*.pdf$\n")
    expect(anchored.allowed?("/sample.pdf")).to be(false)
    expect(anchored.allowed?("/sample.pdf?download=1")).to be(true)
  end
end
