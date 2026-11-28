RSpec.configure do |config|
  config.before { Title::MetadataRefresh.pause_between_titles = 0 }
end
