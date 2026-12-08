# PriceCharting's guide values for a game, read through Scrappa: loose (disks and manual without
# the box), complete in box, sealed, and the box alone. Its PC and MS-DOS games live under
# https://www.pricecharting.com/console/pc-games, and their ids start with "pc-games/".
#
# A title is matched to the PC game whose name is closest to its own (see PriceGuide::Names).
# Several editions of one game share a name, so the one in brackets that matches the title's
# edition wins, then a "[Big Box]" listing, then the plain one. When nothing is close enough the
# admin picks from the Find on PriceCharting page or pastes the link.
module PriceGuide::PriceCharting
  WEBSITE = "https://www.pricecharting.com/game/"
  PC_GAMES = "pc-games/"
  RESULTS_PER_SEARCH = 50
  MAX_GUESSES = 3

  # PriceCharting's condition names, and the TitlePrice condition each is.
  CONDITIONS = {
    "new" => "sealed",
    "cib" => "complete",
    "used" => "loose",
    "loose" => "loose",
    "boxonly" => "box_only"
  }.freeze

  # A game PriceCharting lists, as found by a search.
  Product = Data.define(:id, :name) do
    def url = "#{WEBSITE}#{id}"
  end

  class << self
    def name = "pricecharting"

    def available? = PriceGuide::Scrappa.available?

    # PC games for one search, in PriceCharting's order.
    def search(query)
      data = PriceGuide::Scrappa.get("/pricecharting/search", query: query, page: 1, size: RESULTS_PER_SEARCH)
      data["items"].to_a.filter_map do |item|
        id = item["id"].presence || item["url"].to_s[%r{/game/(.+)\z}, 1]
        id = id.to_s.delete_prefix("/").delete_prefix("game/")
        Product.new(id:, name: item["name"].presence || id.split("/").last.titleize) if id.start_with?(PC_GAMES)
      end
    end

    # PC games that might be the title, closest first. Searches +query+ when given (from the Find
    # on PriceCharting page); otherwise the name as printed on the box, then its core name without
    # packaging words (GameMetadata::SearchTerms) if that finds none.
    #
    # Scrappa's search sometimes can't read PriceCharting's results for a name while its product
    # lookups still work, so when the search fails, the pages PriceCharting would have for those
    # names are tried directly (see guesses). The search's error is raised only when no page is
    # found either, or at once when Scrappa refused the key.
    def candidates(title, query: nil)
      terms = query.present? ? [ query.squish ] : GameMetadata::SearchTerms.for(title.name)
      found = begin
        terms.lazy.map { |term| search(term) }.find(&:any?).to_a
      rescue PriceGuide::Unauthorized
        raise
      rescue PriceGuide::Error => error
        Rails.logger.warn("[PriceCharting] search for #{terms.first.inspect} failed, trying its page by name: #{error.message}")
        guesses(terms).presence || raise(error)
      end

      found.uniq(&:id).sort_by.with_index { |product, index| [ -score(title, product), index ] }
    end

    # PriceCharting names a game's page after it ("Ultima VII: The Black Gate" is
    # pc-games/ultima-vii-the-black-gate), so these are the pages that exist among those for
    # +terms+, with and without a leading "The". Each page tried spends a Scrappa credit.
    def guesses(terms)
      slugs = terms.flat_map { |term| [ term.parameterize, term.parameterize.delete_prefix("the-") ] }.compact_blank.uniq.first(MAX_GUESSES)
      slugs.filter_map { |slug| page("#{PC_GAMES}#{slug}") }
    end

    # Searches worth offering for +title+ on the Find on PriceCharting page: the name on the box,
    # its core name, and the core name with the edition.
    def suggested_queries(title)
      core = GameMetadata::SearchTerms.new(title.name).core
      [ title.name, core, ("#{core || title.name} #{title.edition}" if title.edition.present?) ].compact_blank.uniq { |query| query.downcase }
    end

    # How alike +product+'s name is to the title's, from 0 to 100.
    def match_percent(title, product)
      (PriceGuide::Names.similarity(title.name, product.name) * 100).round
    end

    # The closest candidate when it is close enough to link without asking.
    def best_match(title, candidates)
      best = candidates.first
      best if best && PriceGuide::Names.similarity(title.name, best.name) >= PriceGuide::Names::MATCH
    end

    # How well +product+ fits +title+: name similarity, nudged towards the edition on the box.
    def score(title, product)
      similarity = PriceGuide::Names.similarity(title.name, product.name)
      variant = PriceGuide::Names.variant(product.name).downcase
      edition = title.edition.to_s.downcase

      bonus =
        if variant.empty? then 0.01
        elsif edition.present? && (variant.include?(edition) || edition.include?(variant)) then 0.03
        elsif variant.include?("big box") then 0.02
        else 0
        end
      similarity + bonus
    end

    # The PC game that is this title: the one it is linked to, or the closest one when it is
    # close enough.
    def product_for(title, candidates: nil)
      return Product.new(id: title.pricecharting_id, name: title.name) if title.pricecharting_id

      best_match(title, candidates || self.candidates(title))
    end

    # The guide values for +title+, linking it to its PriceCharting product the first time one
    # matches. Nil when nothing matches, so the admin can pick one or paste the link instead.
    def quotes_for(title)
      product = product_for(title) or return
      title.update_column(:pricecharting_id, product.id) if title.pricecharting_id.nil?
      quotes(product)
    end

    def quotes(product)
      details(product).last
    end

    # The product as PriceCharting names it now, and its values: [ product, quotes ].
    def details(product)
      data = PriceGuide::Scrappa.get("/pricecharting/product", id: product.id)
      named = product.with(name: data.dig("product", "name").presence || product.name.presence || product.id.split("/").last.tr("-", " ").titleize)
      [ named, quotes_from(product, data.dig("product", "prices").to_h) ]
    end

    private
      # The game at +id+ when PriceCharting has a page for it: one Scrappa names or prices.
      def page(id)
        data = PriceGuide::Scrappa.get("/pricecharting/product", id:)
        product = data.is_a?(Hash) ? data["product"] : nil
        return unless product.is_a?(Hash) && (product["name"].present? || quotes_from(Product.new(id:, name: nil), product["prices"].to_h).any?)

        Product.new(id:, name: product["name"].presence || id.delete_prefix(PC_GAMES).tr("-", " ").titleize)
      rescue PriceGuide::Error
        nil
      end

      def quotes_from(product, prices)
        prices.filter_map do |key, price|
          condition = CONDITIONS[key.to_s.downcase.delete("-_")]
          amount = price.is_a?(Hash) ? price["amount"] : price
          next unless condition && amount.to_f.positive?

          currency = price.is_a?(Hash) ? price["currency"].presence || "USD" : "USD"
          PriceGuide::Quote.new(condition:, amount_cents: (BigDecimal(amount.to_s) * 100).round, currency:, url: product.url)
        end.uniq(&:condition)
      end
  end
end
