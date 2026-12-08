# PriceCharting's guide values for a game, read through Scrappa: loose (disks and manual without
# the box), complete in box, sealed, and the box alone. Its PC and MS-DOS games live under
# https://www.pricecharting.com/console/pc-games, and their ids start with "pc-games/".
module PriceGuide::PriceCharting
  WEBSITE = "https://www.pricecharting.com/game/"
  PC_GAMES = "pc-games/"

  # PriceCharting's condition names, and the TitlePrice condition each is.
  CONDITIONS = {
    "new" => "sealed",
    "cib" => "complete",
    "used" => "loose",
    "loose" => "loose",
    "boxonly" => "box_only",
    "box_only" => "box_only"
  }.freeze

  # A game PriceCharting lists, as found by a search.
  Product = Data.define(:id, :name) do
    def url = "#{WEBSITE}#{id}"
  end

  class << self
    def name = "pricecharting"

    def available? = PriceGuide::Scrappa.available?

    # PC games whose name might be the title's, best first.
    def search(query)
      data = PriceGuide::Scrappa.get("/pricecharting/search", query: "#{query} PC", page: 1, size: 20)
      data["items"].to_a.filter_map do |item|
        id = item["id"].presence || item["url"].to_s.delete_prefix(WEBSITE).presence
        Product.new(id:, name: item["name"]) if id&.start_with?(PC_GAMES)
      end
    end

    # The PC game that is this title: the one it is linked to, or the only one with its name.
    def product_for(title)
      return Product.new(id: title.pricecharting_id, name: title.name) if title.pricecharting_id

      same_name = search(title.name).select { |product| Title::SteamLink.comparable(product.name) == Title::SteamLink.comparable(title.name) }
      same_name.first if same_name.one?
    end

    # The guide values for +title+, linking it to its PriceCharting product the first time one
    # matches. Nil when no single PC game matches, so the admin can paste the link instead.
    def quotes_for(title)
      product = product_for(title) or return
      title.update_column(:pricecharting_id, product.id) if title.pricecharting_id.nil?
      quotes(product)
    end

    def quotes(product)
      data = PriceGuide::Scrappa.get("/pricecharting/product", id: product.id)
      prices = data.dig("product", "prices").to_h

      prices.filter_map do |key, price|
        condition = CONDITIONS[key.to_s.downcase.delete("-")] || CONDITIONS[key.to_s.downcase]
        amount = price.is_a?(Hash) ? price["amount"] : price
        next unless condition && amount.to_f.positive?

        PriceGuide::Quote.new(condition:, amount_cents: (BigDecimal(amount.to_s) * 100).round, currency: price.is_a?(Hash) ? price["currency"].presence || "USD" : "USD", url: product.url)
      end.uniq(&:condition)
    end
  end
end
