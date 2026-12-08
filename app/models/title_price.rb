# What a title is worth in one condition, according to one source. See Title::Prices.
class TitlePrice < ApplicationRecord
  # Where a price comes from, in the order the title page lists them. "manual" is a value the
  # superadmin typed in on the admin title form, with a link to where it came from.
  SOURCES = {
    "manual" => "Archive estimate",
    "pricecharting" => "PriceCharting",
    "mercari" => "Mercari sales",
    "ebay" => "eBay listings"
  }.freeze

  belongs_to :title

  # The same conditions a collector picks for their own copy, except that price guides value a
  # loose copy (disks and manual without the box) rather than an incomplete one.
  enum :condition, {
    sealed: "sealed",
    complete: "complete",
    loose: "loose",
    box_only: "box_only"
  }, validate: true

  CONDITION_LABELS = {
    "sealed" => "Sealed",
    "complete" => "Complete in box",
    "loose" => "Loose",
    "box_only" => "Box only"
  }.freeze

  normalizes :url, with: ->(url) { url.strip.presence }

  validates :source, inclusion: { in: SOURCES.keys }
  validates :condition, uniqueness: { scope: %i[ title_id source ] }
  validates :amount_cents, numericality: { only_integer: true, greater_than: 0 }
  validates :currency, format: { with: /\A[A-Z]{3}\z/ }
  validates :url, format: { with: %r{\Ahttps?://\S+\z}, message: "must be a web link" }, allow_nil: true

  before_validation { self.checked_at ||= Time.current }

  scope :in_display_order, -> { in_order_of(:source, SOURCES.keys).in_order_of(:condition, conditions.values) }

  def self.source_label(source) = SOURCES.fetch(source.to_s, source.to_s.humanize)
  def self.condition_label(condition) = CONDITION_LABELS.fetch(condition.to_s, condition.to_s.humanize)

  def source_label = self.class.source_label(source)
  def condition_label = self.class.condition_label(condition)

  def manual? = source == "manual"

  def amount
    amount_cents && amount_cents / 100r
  end

  # Typed in as dollars on the admin form: "24.99", "$1,200" or "40".
  def amount=(value)
    text = value.to_s.delete("$, ").strip
    self.amount_cents = text.match?(/\A\d+(\.\d{1,2})?\z/) ? (BigDecimal(text) * 100).to_i : nil
  end
end
