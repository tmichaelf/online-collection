class Title < ApplicationRecord
  include BoxFaces, BoxFormats, Upkeep, Searchable, Companies, Related, Expansions, Visibility, Prices, History

  has_many :collection_items, dependent: :restrict_with_error
  has_many :collectors, through: :collection_items, source: :user
  # Wanting a title is no reason to keep it in the archive, so deleting it clears it from wantlists.
  has_many :wants, dependent: :delete_all

  # Working notes for superadmins, such as "Rescan bottom". Never shown to visitors.
  has_rich_text :admin_notes

  normalizes :wikidata_id, with: ->(id) { id.strip.upcase.presence }
  normalizes :igdb_url, :wikipedia_url, with: ->(url) { url.strip.presence }

  before_validation :take_release_year_from_release_date

  validates :name, presence: true
  validates :release_year, numericality: { only_integer: true, in: 1970..2100 }, allow_nil: true
  validates :box_width_mm, :box_height_mm, :box_depth_mm, numericality: { only_integer: true, in: 10..1000 }, allow_nil: true
  validates :critic_score, numericality: { only_integer: true, in: 0..100 }, allow_nil: true
  validates :critic_review_count, numericality: { only_integer: true, greater_than_or_equal_to: 0 }, allow_nil: true
  validates :wikidata_id, format: { with: /\AQ\d+\z/, message: "must look like Q12345" }, allow_nil: true
  validates :igdb_url, format: { with: %r{\Ahttps://(www\.)?igdb\.com/games/[^/\s]+\z}, message: "must be an igdb.com/games/ link" }, allow_nil: true
  validates :steam_app_id, numericality: { only_integer: true, greater_than: 0 }, allow_nil: true
  validates :wikipedia_url, format: { with: %r{\Ahttps://[a-z-]+\.(m\.)?wikipedia\.org/wiki/\S+\z}, message: "must be a wikipedia.org/wiki/ link" }, allow_nil: true

  scope :alphabetical, -> { order(:name) }

  # What the admin title list's filters may search on. Ransack only searches what is listed here.
  def self.ransackable_attributes(_auth_object = nil) = %w[ name publisher developer platform genre series release_year box_format ]
  def self.ransackable_associations(_auth_object = nil) = []
  def self.ransackable_scopes(_auth_object = nil) = %i[ needing ]

  # The readable part of the title's link, as in /titles/2/caesar-iii.
  def slug
    name.to_s.parameterize.presence
  end

  # The archive's catalogue number, as printed on title cards and the title page.
  def record_number
    format("%04d", id)
  end

  def wikidata_url
    "https://www.wikidata.org/wiki/#{wikidata_id}" if wikidata_id
  end

  # The Steam app id, given as the number or as a store link such as
  # https://store.steampowered.com/app/517790/Caesar_3/ pasted from the browser.
  def steam_app_id=(value)
    value = value.strip.then { |text| text[%r{steampowered\.com/app/(\d+)}, 1] || text } if value.is_a?(String)
    super(value.presence)
  end

  # The game's page on the Steam store, for the many old games that are still sold there.
  def steam_url
    "https://store.steampowered.com/app/#{steam_app_id}/" if steam_app_id
  end

  # Where to read more about the game, as [ label, url ] pairs.
  def reference_links
    { "Wikipedia" => wikipedia_url, "IGDB" => igdb_url, "Wikidata" => wikidata_url, "Steam" => steam_url }.compact.to_a
  end

  private
    # A full release date is the more precise record, so the year (used for filters and sorting) follows it.
    def take_release_year_from_release_date
      self.release_year = released_on.year if released_on
    end
end
