# What big box copies of a game have recently sold for on Mercari US, read through Scrappa.
#
# Each sold listing is sorted into a condition by PriceGuide::Listings, and the value for each
# condition is the median sale, with how many sales it came from.
module PriceGuide::Mercari
  SEARCH_URL = "https://www.mercari.com/search/"
  NEW = "New"

  class << self
    def name = "mercari"

    def available? = PriceGuide::Scrappa.available?

    # Tries "<name> PC big box" first, then the broader "<name> PC" when that finds no sales of
    # this game. An empty list means no recent sales, not a failure.
    def quotes_for(title)
      query, sales = queries(title).lazy.map { |query| [ query, sold_listings(title, query) ] }.find { |_, sales| sales.any? }
      return [] unless sales

      sales.group_by { |listing| condition_of(listing) }.except(nil).map do |condition, listings|
        PriceGuide::Quote.new(condition:, amount_cents: PriceGuide::Listings.median_cents(listings.map { |listing| listing["price"] }), url: search_url(query), sample_size: listings.size)
      end
    end

    def condition_of(listing)
      PriceGuide::Listings.condition_of(listing["title"], new: listing.dig("condition", "name") == NEW)
    end

    private
      def queries(title)
        name = GameMetadata::SearchTerms.new(title.name).core || title.name
        [ "#{name} PC big box", "#{name} PC" ]
      end

      def sold_listings(title, query)
        data = PriceGuide::Scrappa.get("/mercari/search", market: "us", query:, status: "sold", sort: "newest", page: 1)

        data["items"].to_a.select do |listing|
          listing["currency"].to_s.in?([ "", "USD" ]) && listing["price"].to_f.positive? && PriceGuide::Names.mentions?(listing["title"], title.name)
        end
      end

      def search_url(query)
        "#{SEARCH_URL}?#{URI.encode_www_form(keyword: query, itemStatuses: 2)}"
      end
  end
end
