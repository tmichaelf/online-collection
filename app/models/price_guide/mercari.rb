# What big box copies of a game have recently sold for on Mercari US, read through Scrappa.
#
# Mercari has no "complete in box" field, so each sold listing is sorted by its condition and
# the words in its title: "sealed" or a New condition is sealed, "box only" or "empty box" is
# the box alone, "disk only" or "no box" is loose, and the rest of the listings that mention a
# box are complete. The value for each is the median sale, with how many sales it came from.
module PriceGuide::Mercari
  SEARCH_URL = "https://www.mercari.com/search/"
  NEW = "New"

  BOX_ONLY = /\b(box only|empty box|box and manual only|no (?:disks?|discs?|cds?|game))\b/i
  LOOSE = /\b(dis[ck]s? only|cds? only|no box|loose|manual only|game only)\b/i
  SEALED = /\b(sealed|nib|nisb|brand new)\b/i
  BOXED = /\b(big ?box|box|boxed|cib|complete)\b/i

  class << self
    def name = "mercari"

    def available? = PriceGuide::Scrappa.available?

    # Tries "<name> PC big box" first, then the broader "<name> PC" when that finds no sales of
    # this game. An empty list means no recent sales, not a failure.
    def quotes_for(title)
      query, sales = queries(title).lazy.map { |query| [ query, sold_listings(title, query) ] }.find { |_, sales| sales.any? }
      return [] unless sales

      sales.group_by { |listing| condition_of(listing) }.except(nil).map do |condition, listings|
        PriceGuide::Quote.new(condition:, amount_cents: median(listings.map { |listing| listing["price"] }), url: search_url(query), sample_size: listings.size)
      end
    end

    def condition_of(listing)
      text = listing["title"].to_s
      if text.match?(BOX_ONLY) then "box_only"
      elsif text.match?(LOOSE) then "loose"
      elsif text.match?(SEALED) || listing.dig("condition", "name") == NEW then "sealed"
      elsif text.match?(BOXED) then "complete"
      end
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

      def median(prices)
        sorted = prices.map { |price| (BigDecimal(price.to_s) * 100).round }.sort
        middle = sorted.size / 2
        sorted.size.odd? ? sorted[middle] : ((sorted[middle - 1] + sorted[middle]) / 2.0).round
      end

      def search_url(query)
        "#{SEARCH_URL}?#{URI.encode_www_form(keyword: query, itemStatuses: 2)}"
      end
  end
end
