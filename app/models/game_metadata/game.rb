# One game found in a metadata source. Search matches carry a name, year and hint;
# GameMetadata.find fills in the rest.
class GameMetadata::Game < Data.define(:id, :source, :name, :release_year, :hint, :publisher, :developer, :genre, :platform, :description, :url)
  TITLE_ATTRIBUTES = %i[ name publisher developer release_year genre platform description ].freeze

  def initialize(id:, source:, name:, release_year: nil, hint: nil, publisher: nil, developer: nil, genre: nil, platform: nil, description: nil, url: nil)
    super
  end

  # The details as Title attributes, leaving out any the source didn't know.
  def title_attributes
    to_h.slice(*TITLE_ATTRIBUTES).compact_blank
  end
end
