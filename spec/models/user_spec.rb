require "rails_helper"

RSpec.describe User, type: :model do
  subject { build(:user) }

  it { is_expected.to have_many(:collection_items).dependent(:destroy) }
  it { is_expected.to have_many(:titles).through(:collection_items) }
  it { is_expected.to validate_presence_of(:username) }
  it { is_expected.to validate_uniqueness_of(:username).case_insensitive }
  it { is_expected.to validate_length_of(:password).is_at_least(8) }

  it "normalizes username and email address" do
    user = build(:user, username: " Michael ", email: " Michael@Example.COM ")
    expect(user.username).to eq("michael")
    expect(user.email).to eq("michael@example.com")
  end

  it "rejects usernames with spaces or symbols" do
    expect(build(:user, username: "big box!")).not_to be_valid
  end

  it "uses the username in URLs" do
    expect(build(:user, username: "michael").to_param).to eq("michael")
  end

  describe ".demo" do
    it "finds the configured demo collector" do
      demo = create(:user, username: Rails.configuration.x.demo_collector)
      expect(User.demo).to eq(demo)
    end
  end
end

RSpec.describe User, ".from_steam", type: :model do
  def auth(uid: "76561197960287930", nickname: "Big Box Fan")
    OmniAuth::AuthHash.new(provider: "steam", uid: uid, info: { nickname: nickname })
  end

  it "makes an account without an email or password, named after the Steam name" do
    user = User.from_steam(auth)
    expect(user).to be_persisted
    expect(user).to have_attributes(username: "big-box-fan", email: nil, steam_uid: "76561197960287930")
    expect(user).not_to be_password
  end

  it "finds the account it made before" do
    user = User.from_steam(auth)
    expect(User.from_steam(auth(nickname: "New Name"))).to eq(user)
  end

  it "numbers a username that's taken" do
    create(:user, username: "big-box-fan")
    expect(User.from_steam(auth).username).to eq("big-box-fan-2")
  end

  it "falls back to the Steam ID when the Steam name can't be a username" do
    expect(User.from_steam(auth(nickname: "★")).username).to eq("steam-76561197960287930")
    expect(User.from_steam(auth(uid: "1", nickname: nil)).username).to eq("steam-1")
  end

  it "turns accented and long Steam names into valid usernames" do
    expect(User.available_username("Zoë the Collector!!", fallback: "x")).to eq("zoe-the-collector")
    expect(User.available_username("a" * 40, fallback: "x").length).to eq(26)
  end

  it "still asks other accounts for an email address and password" do
    expect(build(:user, email: nil)).not_to be_valid
    expect(build(:user, password: nil)).not_to be_valid
  end

  it "lets two Steam accounts go without an email address" do
    User.from_steam(auth)
    expect(User.from_steam(auth(uid: "2", nickname: "Other"))).to be_persisted
  end
end
