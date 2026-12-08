# Looks up what big box games sell for, for Title::PriceRefresh. Each source answers with
# Quotes, one per condition it has a value for; TitlePrice stores them against the title.
#
# The sources go through Scrappa (https://scrappa.co), which needs its API key:
#
#   bin/rails credentials:edit   # then add:
#   scrappa:
#     key: ...
#
# or set SCRAPPA_API_KEY in the environment. Without a key there are no sources to refresh from.
module PriceGuide
  class Error < StandardError; end

  # One value from a source: what a copy in +condition+ (a TitlePrice condition) goes for.
  Quote = Data.define(:condition, :amount_cents, :currency, :url, :sample_size) do
    def initialize(condition:, amount_cents:, currency: "USD", url: nil, sample_size: nil)
      super
    end
  end

  class << self
    def sources
      [ PriceCharting, Mercari ].select(&:available?)
    end
  end
end
