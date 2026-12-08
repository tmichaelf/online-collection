# What big box copies of a game are listed for on eBay US right now, from eBay's own Browse API
# (https://developer.ebay.com/api-docs/buy/browse/overview.html). The Browse API only shows live
# listings, so these are asking prices: eBay keeps sold prices behind its restricted Marketplace
# Insights API. Buy It Now listings in Video Games are sorted into conditions by
# PriceGuide::Listings (a New listing is sealed), and each condition's value is the median.
#
# Needs a free eBay developer Production keyset (https://developer.ebay.com):
#
#   bin/rails credentials:edit   # then add:
#   ebay:
#     client_id: ...      # the App ID
#     client_secret: ...  # the Cert ID
#
# or set EBAY_CLIENT_ID and EBAY_CLIENT_SECRET in the environment.
module PriceGuide::Ebay
  TOKEN_URL = "https://api.ebay.com/identity/v1/oauth2/token"
  SEARCH_URL = "https://api.ebay.com/buy/browse/v1/item_summary/search"
  WEBSITE_SEARCH_URL = "https://www.ebay.com/sch/i.html"
  SCOPE = "https://api.ebay.com/oauth/api_scope"
  VIDEO_GAMES = "139973"
  NEW = "1000"
  LISTINGS_PER_SEARCH = 100
  CACHE_TTL = 12.hours

  class << self
    def name = "ebay"

    def available?
      client_id.present? && client_secret.present?
    end

    # Tries "<name> PC big box" first, then the broader "<name> PC" when that finds no listings
    # of this game. An empty list means nothing is for sale right now.
    def quotes_for(title)
      query, listings = queries(title).lazy.map { |query| [ query, listings(title, query) ] }.find { |_, listings| listings.any? }
      return [] unless listings

      listings.group_by { |listing| condition_of(listing) }.except(nil).map do |condition, matching|
        PriceGuide::Quote.new(
          condition:, url: website_url(query), sample_size: matching.size,
          amount_cents: PriceGuide::Listings.median_cents(matching.map { |listing| listing.dig("price", "value") })
        )
      end
    end

    def condition_of(listing)
      PriceGuide::Listings.condition_of(listing["title"], new: listing["conditionId"].to_s == NEW)
    end

    def reset_access_token
      @access_token = nil
    end

    private
      def client_id = Rails.application.credentials.dig(:ebay, :client_id).presence || ENV["EBAY_CLIENT_ID"].presence
      def client_secret = Rails.application.credentials.dig(:ebay, :client_secret).presence || ENV["EBAY_CLIENT_SECRET"].presence

      def queries(title)
        name = GameMetadata::SearchTerms.new(title.name).core || title.name
        [ "#{name} PC big box", "#{name} PC" ]
      end

      def listings(title, query)
        search(query).select do |listing|
          listing.dig("price", "currency") == "USD" && listing.dig("price", "value").to_f.positive? &&
            PriceGuide::Names.mentions?(listing["title"], title.name)
        end
      end

      def search(query)
        Rails.cache.fetch([ "price_guide", "ebay", :search, query.downcase ], expires_in: CACHE_TTL) do
          params = { q: query, category_ids: VIDEO_GAMES, filter: "buyingOptions:{FIXED_PRICE},priceCurrency:USD", limit: LISTINGS_PER_SEARCH }
          headers = { "Authorization" => "Bearer #{access_token}", "X-EBAY-C-MARKETPLACE-ID" => "EBAY_US" }
          connection.get(SEARCH_URL, params:, headers:).fetch("itemSummaries", [])
        end
      rescue GameMetadata::Connection::Unauthorized
        reset_access_token
        raise PriceGuide::Error, "eBay refused the access token"
      rescue GameMetadata::Error => error
        raise PriceGuide::Error, error.message
      end

      # Application tokens last two hours, so one is kept in memory until it nears expiry.
      def access_token
        @access_token = nil if @access_token && @access_token[:expires_at].past?
        @access_token ||= begin
          credentials = Base64.strict_encode64("#{client_id}:#{client_secret}")
          response = connection.post(TOKEN_URL, form: { grant_type: "client_credentials", scope: SCOPE }, headers: { "Authorization" => "Basic #{credentials}" })
          { value: response.fetch("access_token"), expires_at: (response.fetch("expires_in").to_i - 300).seconds.from_now }
        end
        @access_token[:value]
      rescue GameMetadata::Error => error
        raise PriceGuide::Error, "eBay wouldn't give an access token: #{error.message}"
      end

      def website_url(query)
        "#{WEBSITE_SEARCH_URL}?#{URI.encode_www_form(_nkw: query, _sacat: VIDEO_GAMES, LH_BIN: 1)}"
      end

      def connection
        GameMetadata::Connection.new(open_timeout: 5, read_timeout: 15)
      end
  end
end
