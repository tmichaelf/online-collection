# What a title sells for, from several sources side by side (TitlePrice). The admin title form
# takes hand-typed values; Title::PriceRefresh fills in the ones fetched from price guides.
module Title::Prices
  extend ActiveSupport::Concern

  included do
    has_many :prices, -> { in_display_order }, class_name: "TitlePrice", dependent: :delete_all, inverse_of: :title

    # The admin form shows a row for each condition; a row left blank is skipped, and blanking
    # a saved one removes it.
    accepts_nested_attributes_for :prices, allow_destroy: true, reject_if: :blank_new_price?

    validates :pricecharting_id, format: { with: %r{\A[a-z0-9-]+/[a-z0-9-]+\z}, message: "must be a pricecharting.com/game/ link" }, allow_nil: true
  end

  # The PriceCharting product, given as its id or as the link pasted from the browser, such as
  # https://www.pricecharting.com/game/pc-games/ultima-vii-the-black-gate.
  def pricecharting_id=(value)
    value = value.to_s.strip.then { |text| text[%r{pricecharting\.com/(?:[a-z]{2}/)?game/([^?#\s]+)}, 1]&.delete_suffix("/") || text }
    super(value.presence)
  end

  def pricecharting_url
    "#{PriceGuide::PriceCharting::WEBSITE}#{pricecharting_id}" if pricecharting_id
  end

  # The form only edits hand-typed values, so every row is a manual one. A saved value whose
  # amount is cleared is removed rather than left invalid.
  def prices_attributes=(attributes)
    rows = attributes.is_a?(Array) ? attributes : attributes.to_h.values
    super(rows.map do |row|
      row = row.to_h.stringify_keys.except("source")
      if row["id"].blank? then row.merge("source" => "manual")
      elsif row["amount"].to_s.strip.empty? then row.merge("_destroy" => "1")
      else row
      end
    end)
  end

  # The lowest and highest value for a condition across sources, as a Range of cents, or nil.
  def price_range(condition)
    amounts = prices.select { |price| price.condition == condition.to_s }.map(&:amount_cents)
    amounts.min..amounts.max if amounts.any?
  end

  # A saved row and a new one for every condition without a hand-typed value, for the admin form.
  def manual_prices_for_form
    TitlePrice.conditions.keys.map do |condition|
      prices.find { |price| price.manual? && price.condition == condition } || prices.build(source: "manual", condition: condition)
    end
  end

  private
    def blank_new_price?(attributes)
      attributes["id"].blank? && attributes["amount"].blank?
    end
end
