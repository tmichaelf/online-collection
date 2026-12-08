# One issue of a History Time publication, as listed in the publisher's shop: its number, cover,
# theme, and the articles inside.
#
# Numbers come in two styles. Older issues are numbered by volume, as in Ancient Warfare XVII.6
# (volume 17, issue 6); later ones simply count on, as in Ancient Warfare 109 or Medieval World 24.
# Issues with a plain number always came after the ones numbered by volume. Ancient History also
# has an issue 0, a free preview published before issue 1.
class HistoryTime::Issue < ApplicationRecord
  ISSUES_PER_SHELF = 12

  belongs_to :publication
  has_many :copies, dependent: :delete_all

  has_one_attached :cover do |attachable|
    attachable.variant :thumb, resize_to_limit: [ 320, 452 ], format: :webp, preprocessed: true
    attachable.variant :display, resize_to_limit: [ 1000, 1414 ], format: :webp, preprocessed: true
  end

  validates :name, :number, presence: true
  validates :issue_number, numericality: { only_integer: true, greater_than_or_equal_to: 0 }
  validates :volume, numericality: { only_integer: true, greater_than: 0 }, allow_nil: true
  validates :slug, presence: true, uniqueness: { scope: :publication_id }
  validates :shop_product_id, presence: true, uniqueness: true

  scope :newest_first, -> { order(arel_table[:volume].desc.nulls_first, issue_number: :desc) }
  scope :oldest_first, -> { order(arel_table[:volume].asc.nulls_last, issue_number: :asc) }

  # Groups issues, already in order, into the shelves of a publication's page: one per volume for
  # issues numbered by volume, and runs of twelve for issues with a plain number.
  def self.shelve(issues)
    issues.chunk_while { |a, b| a.shelf_key == b.shelf_key }.map do |shelf|
      [ shelf.first.volume ? "Volume #{shelf.first.volume_numeral}" : run_label(shelf), shelf ]
    end
  end

  def self.run_label(issues)
    first, last = issues.map(&:issue_number).minmax
    first == last ? "Issue #{first}" : "Issues #{first}–#{last}"
  end
  private_class_method :run_label

  # "XVII.6" or "109", as the magazine prints it.
  def self.number_from(volume:, issue_number:)
    volume ? "#{HistoryTime::RomanNumeral.format(volume)}.#{issue_number}" : issue_number.to_s
  end

  def to_param
    slug
  end

  def volume_numeral
    HistoryTime::RomanNumeral.format(volume) if volume
  end

  # Issue 0 shares the first shelf with issues 1 to 12.
  def shelf_key
    volume ? [ :volume, volume ] : [ :run, ([ issue_number, 1 ].max - 1) / ISSUES_PER_SHELF ]
  end

  # The theme names the issue better than its number does, when the publisher gave one.
  def headline
    theme.presence || name
  end

  def previous_issue
    neighbours.first
  end

  def next_issue
    neighbours.last
  end

  private
    def neighbours
      @neighbours ||= begin
        siblings = publication.issues.oldest_first.to_a
        index = siblings.index(self)
        [ (siblings[index - 1] if index&.positive?), (siblings[index + 1] if index) ]
      end
    end
end
