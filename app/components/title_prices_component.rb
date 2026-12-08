# What the title sells for. One card per condition, complete in box first: a typical value (the
# median across sources), the spread on a small scale with a mark for each source, and each
# source's own figure with what it is based on. A signed-in collector's own condition is marked
# "Your copy". The sources, with links and when they were checked, are listed underneath.
class TitlePricesComponent < ApplicationComponent
  # Which card a collector's copy belongs to: an incomplete copy is valued like a loose one.
  COPY_CONDITIONS = { "sealed" => "sealed", "complete" => "complete", "incomplete" => "loose", "box_only" => "box_only" }.freeze
  CARD_ORDER = %w[ complete sealed loose box_only ].freeze

  # One condition's values across sources.
  Card = Data.define(:condition, :prices) do
    def label = TitlePrice.condition_label(condition)
    def amounts = prices.map(&:amount_cents).sort

    def typical
      middle = amounts.size / 2
      amounts.size.odd? ? amounts[middle] : ((amounts[middle - 1] + amounts[middle]) / 2.0).round
    end

    def low = amounts.first
    def high = amounts.last
    def spread? = low != high

    # Where +cents+ sits on the card's scale, as a percentage. The scale runs a little past the
    # lowest and highest value so their marks aren't cut off at the ends.
    def position(cents)
      return 50 unless spread?

      padding = (high - low) * 0.08
      ((cents - low + padding) / (high - low + 2 * padding) * 100).round(1)
    end
  end

  def initialize(title:, copy_condition: nil)
    @title = title
    @prices = title.prices.to_a.select(&:persisted?)
    @copy_condition = COPY_CONDITIONS[copy_condition.to_s]
  end

  def render?
    @prices.any?
  end

  def cards
    @cards ||= @prices.group_by(&:condition)
      .sort_by { |condition, _| CARD_ORDER.index(condition) }
      .map { |condition, prices| Card.new(condition:, prices: prices.sort_by { |price| TitlePrice::SOURCES.keys.index(price.source) }) }
  end

  def copy?(card) = card.condition == @copy_condition

  def sources
    @prices.group_by(&:source).sort_by { |source, _| TitlePrice::SOURCES.keys.index(source) }.map do |source, prices|
      [ source, prices.filter_map(&:url).first, prices.map(&:checked_at).max ]
    end
  end

  # The card's headline: one value when the sources agree or there is only one, the range when
  # there are just two to go on, and the typical (median) value when three or more do.
  def headline(card)
    if !card.spread? then money(card.typical)
    elsif card.prices.size == 2 then "#{money(card.low)}–#{money(card.high)}"
    else money(card.typical)
    end
  end

  def range_note(card)
    if !card.spread? && card.prices.many? then "#{card.prices.size} sources agree"
    elsif !card.spread? then "From #{card.prices.first.source_label} only"
    elsif card.prices.size == 2 then "From #{card.prices.map(&:source_label).to_sentence}"
    else "Typical of #{card.prices.size} sources, #{money(card.low)} to #{money(card.high)}"
    end
  end

  def money(cents)
    helpers.number_to_currency(cents / 100.0, precision: cents % 100 == 0 ? 0 : 2)
  end

  # What a source's figure is based on: "price guide", "median of 3 recent sales" or "set by hand".
  def basis(price)
    case price.source
    when "mercari"
      if price.sample_size.to_i > 1 then "median of #{price.sample_size} recent sales"
      elsif price.sample_size == 1 then "1 recent sale"
      else "recent sales"
      end
    when "ebay"
      count = price.sample_size.to_i
      count > 1 ? "median of #{count} asking prices" : "asking price"
    when "pricecharting" then "price guide"
    else "set by hand"
    end
  end

  def checked(time)
    tag.time(time.strftime("%b %-d, %Y"), datetime: time.iso8601, title: "#{helpers.time_ago_in_words(time)} ago")
  end
end
