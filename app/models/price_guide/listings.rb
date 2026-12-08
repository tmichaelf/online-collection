# Sorting marketplace listings into TitlePrice conditions, and averaging them, for the sources
# that read individual listings (Mercari, eBay). Marketplaces have no "complete in box" field,
# so a listing is sorted by its New condition and the words in its title: "sealed" is sealed,
# "box only" or "empty box" is the box alone, "disk only" or "no box" is loose, and the rest
# that mention a box are complete. Listings that say none of these are left out.
module PriceGuide::Listings
  BOX_ONLY = /\b(box only|empty box|box and manual only|no (?:disks?|discs?|cds?|game))\b/i
  LOOSE = /\b(dis[ck]s? only|cds? only|no box|loose|manual only|game only)\b/i
  SEALED = /\b(sealed|nib|nisb|brand new)\b/i
  BOXED = /\b(big ?box|box|boxed|cib|complete)\b/i

  module_function

  def condition_of(listing_title, new: false)
    text = listing_title.to_s
    if text.match?(BOX_ONLY) then "box_only"
    elsif text.match?(LOOSE) then "loose"
    elsif text.match?(SEALED) || new then "sealed"
    elsif text.match?(BOXED) then "complete"
    end
  end

  # The middle price, in cents, of prices given in dollars.
  def median_cents(prices)
    sorted = prices.map { |price| (BigDecimal(price.to_s) * 100).round }.sort
    middle = sorted.size / 2
    sorted.size.odd? ? sorted[middle] : ((sorted[middle - 1] + sorted[middle]) / 2.0).round
  end
end
