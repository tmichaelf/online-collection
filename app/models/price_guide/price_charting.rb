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

    # PC games that might be the title, closest first. Searches the name as printed on the box,
    # then its core name without packaging words (GameMetadata::SearchTerms) if that finds none.
    def candidates(title)
      found = GameMetadata::SearchTerms.for(title.name).lazy.map { |term| search(term) }.find(&:any?).to_a
      found.uniq(&:id).sort_by.with_index { |product, index| [ -score(title, product), index ] }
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

      best = (candidates || self.candidates(title)).first
      best if best && PriceGuide::Names.similarity(title.name, best.name) >= PriceGuide::Names::MATCH
    end

    # The guide values for +title+, linking it to its PriceCharting product the first time one
    # matches. Nil when nothing matches, so the admin can pick one or paste the link instead.
    def quotes_for(title)
      product = product_for(title) or return
      title.update_column(:pricecharting_id, product.id) if title.pricecharting_id.nil?
      quotes(product)
    end

    def quotes(product)
      data = PriceGuide::Scrappa.get("/pricecharting/product", id: product.id)
      prices = data.dig("product", "prices").to_h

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
