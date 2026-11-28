# Fetches a title's game details again from the game databases (GameMetadata) and works out
# what would change, so the admin can choose which fields to update.
#
# The game is found by the IGDB link or Wikidata id stored on the title, and otherwise by
# searching for its name: a single match with the same name (and year, when the title has one)
# is used, and anything less certain is left for the admin to pick from +candidates+.
#
# Only game metadata is refreshed. The name, and everything about the physical copy (edition,
# media, box contents, system requirements, dimensions, photos), are never touched.
class Title::MetadataRefresh
  FIELDS = (GameMetadata::Game::TITLE_ATTRIBUTES - %i[ name ]).freeze

  # One field the game databases disagree with. +from+ is blank when the refresh only fills it in.
  Change = Data.define(:attribute, :from, :to) do
    def fill? = from.blank?
  end

  # Seconds to wait between titles in fill_blanks_for_all, to stay under IGDB's rate limit.
  class_attribute :pause_between_titles, default: 0.5

  # Fills in only the blank metadata fields of each title that matches one game for certain,
  # yielding each title with what happened: :updated, :unchanged, :unmatched or :failed.
  def self.fill_blanks_for_all(titles)
    titles.find_each.with_index do |title, index|
      sleep pause_between_titles if index.positive? && pause_between_titles.positive?
      refresh = new(title)

      result =
        if refresh.game.nil? then :unmatched
        elsif refresh.fill_blanks then refresh.applied.any? ? :updated : :unchanged
        else :failed
        end
      yield title, result, refresh if block_given?
    rescue GameMetadata::Error => error
      Rails.logger.warn("[MetadataRefresh] #{title.name}: #{error.message}")
      yield title, :failed, refresh if block_given?
    end
  end

  attr_reader :title, :applied

  def initialize(title, game_id: nil)
    @title = title
    @game_id = game_id.presence
    @applied = []
  end

  # The game to take details from, or nil when it isn't certain which game the title is.
  def game
    return @game if defined?(@game)
    @game = @game_id ? GameMetadata.find(@game_id) : linked_game || matched_game
  end

  # Games found by searching for the title's name, for the admin to pick from.
  def candidates
    @candidates ||= GameMetadata.search(title.name)
  end

  def changes
    @changes ||= game ? game.title_attributes.slice(*FIELDS).filter_map { |attribute, value| change_for(attribute, value) } : []
  end

  # Updates the title with the named fields (those changes the admin ticked). Returns false if it didn't save.
  def apply(attributes)
    attributes = Array(attributes).map(&:to_s)
    picked = changes.select { |change| attributes.include?(change.attribute.to_s) }
    return true if picked.empty?

    title.update(picked.to_h { |change| [ change.attribute, change.to ] }).tap { |saved| @applied = picked if saved }
  end

  def fill_blanks
    apply(changes.select(&:fill?).map(&:attribute))
  end

  private
    # The game the title's stored links point at. IGDB is preferred for its fuller details,
    # and Wikidata items often name the IGDB game too.
    def linked_game
      if title.igdb_url && GameMetadata::Igdb.available?
        GameMetadata::Igdb.find_by_url(title.igdb_url)
      elsif title.wikidata_id
        wikidata = GameMetadata.find("wikidata-#{title.wikidata_id}")
        igdb_game_at(wikidata.igdb_url) || wikidata
      end
    rescue GameMetadata::NotFound
      nil
    end

    def igdb_game_at(url)
      GameMetadata::Igdb.find_by_url(url) if url && GameMetadata::Igdb.available?
    rescue GameMetadata::NotFound
      nil
    end

    def matched_game
      matches = candidates.select { |game| comparable(game.name) == comparable(title.name) }
      matches = matches.select { |game| game.release_year == title.release_year } if title.release_year
      GameMetadata.find(matches.first.id) if matches.one?
    end

    def comparable(name)
      I18n.transliterate(name.to_s).downcase.gsub(/[^a-z0-9]+/, " ").squish
    end

    def change_for(attribute, value)
      value = Title.normalize_value_for(attribute, Title.type_for_attribute(attribute).cast(value))
      current = title.public_send(attribute)
      Change.new(attribute:, from: current, to: value) unless current == value || value.blank?
    end
end
