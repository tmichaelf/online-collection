# Looks up what big box games sell for, for Title::PriceRefresh. Each source answers with
# Quotes, one per condition it has a value for; TitlePrice stores them against the title.
#
# PriceCharting and Mercari go through Scrappa (https://scrappa.co), which needs its API key:
#
#   bin/rails credentials:edit   # then add:
#   scrappa:
#     key: ...
#
# or set SCRAPPA_API_KEY in the environment. eBay needs its own developer keys (see PriceGuide::Ebay).
# A source without its keys is skipped.
module PriceGuide
  class Error < StandardError; end
  class Unauthorized < Error; end

  # One value from a source: what a copy in +condition+ (a TitlePrice condition) goes for.
  Quote = Data.define(:condition, :amount_cents, :currency, :url, :sample_size) do
    def initialize(condition:, amount_cents:, currency: "USD", url: nil, sample_size: nil)
      super
    end
  end

  class << self
    def sources
      [ PriceCharting, Mercari, Ebay ].select(&:available?)
    end
  end
end
