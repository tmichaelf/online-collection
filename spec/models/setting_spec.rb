require "rails_helper"

RSpec.describe Setting do
  it "keeps a single row, made with the defaults when first asked for" do
    expect { Setting.instance }.to change(Setting, :count).from(0).to(1)
    expect(Setting.instance).to eq(Setting.first)
    expect(Setting.instance).to be_every_title
    expect(Setting.count).to eq(1)
  end

  it "only accepts the known title visibilities" do
    setting = Setting.instance
    expect(setting.update(title_visibility: "photographed")).to be(true)
    expect(setting.update(title_visibility: "nonsense")).to be(false)
    expect(setting.errors[:title_visibility]).to be_present
  end

  it "labels every title visibility for the settings form" do
    expect(Setting.title_visibility_options.map(&:last)).to eq(Setting.title_visibilities.keys)
  end
end
