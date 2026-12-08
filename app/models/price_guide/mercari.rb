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

    def quotes_for(title)
      sales = sold_listings(title)

      sales.group_by { |listing| condition_of(listing) }.except(nil).map do |condition, listings|
        PriceGuide::Quote.new(condition:, amount_cents: median(listings.map { |listing| listing["price"] }), url: search_url(title), sample_size: listings.size)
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
      def query(title)
        "#{title.name} PC big box"
      end

      def sold_listings(title)
        name = Title::SteamLink.comparable(title.name)
        data = PriceGuide::Scrappa.get("/mercari/search", market: "us", query: query(title), status: "sold", sort: "newest", page: 1)

        data["items"].to_a.select do |listing|
          listing["currency"].to_s.in?([ "", "USD" ]) && listing["price"].to_f.positive? &&
            " #{Title::SteamLink.comparable(listing["title"])} ".include?(" #{name} ")
        end
      end

      def median(prices)
        sorted = prices.map { |price| (BigDecimal(price.to_s) * 100).round }.sort
        middle = sorted.size / 2
        sorted.size.odd? ? sorted[middle] : ((sorted[middle - 1] + sorted[middle]) / 2.0).round
      end

      def search_url(title)
        "#{SEARCH_URL}?#{URI.encode_www_form(keyword: query(title), itemStatuses: 2)}"
      end
  end
end
