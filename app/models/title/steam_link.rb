# Finds a title's game on the Steam store (GameMetadata::Steam), so the title page can link to it.
#
# Store names often differ from the box: "Caesar™ 3" for Caesar III, or "The Settlers® II
# (History Edition)". Names are compared with trademarks, edition suffixes and Roman numerals
# smoothed out. A single game with the same name is linked; when several share it, the one by
# the title's publisher or developer is. Anything less certain is left for the admin to pick.
class Title::SteamLink
  EDITION = /[\s:\-–—(]*\b(?:history|gold|classic|complete|definitive|enhanced|anniversary|collector'?s|deluxe|special|game of the year|goty|steam)\b(?:\s+edition)?\)?\z/i
  ROMAN = { "ii" => "2", "iii" => "3", "iv" => "4", "v" => "5", "vi" => "6", "vii" => "7", "viii" => "8", "ix" => "9", "x" => "10" }.freeze

  # Seconds to wait between titles in link_all, to go easy on the store search.
  class_attribute :pause_between_titles, default: 0.5

  # Links each title that has no Steam page yet and matches one game for certain, yielding each
  # title with what happened: :linked, :unmatched or :failed.
  def self.link_all(titles)
    titles.where(steam_app_id: nil).find_each.with_index do |title, index|
      sleep pause_between_titles if index.positive? && pause_between_titles.positive?
      link = new(title)

      result =
        if link.app.nil? then :unmatched
        elsif link.save then :linked
        else :failed
        end
      yield title, result, link if block_given?
    rescue GameMetadata::Error => error
      Rails.logger.warn("[SteamLink] #{title.name}: #{error.message}")
      yield title, :failed, link if block_given?
    end
  end

  def self.comparable(name)
    name = I18n.transliterate(name.to_s.delete("™®©")).downcase.sub(EDITION, "")
    name.gsub(/[^a-z0-9]+/, " ").split.map { |word| ROMAN.fetch(word, word) }.join(" ")
  end

  attr_reader :title

  def initialize(title)
    @title = title
  end

  # Store games found by searching for the title's name, for the admin to pick from.
  def candidates
    @candidates ||= GameMetadata::Steam.search(title.name)
  end

  # The store game this title is, or nil when that isn't certain.
  def app
    return @app if defined?(@app)

    same_name = candidates.select { |app| self.class.comparable(app.name) == self.class.comparable(title.name) }
    same_name = same_name.select { |app| by_same_company?(app) }.presence || same_name if same_name.many?
    @app = same_name.first if same_name.one?
  end

  def save
    app.present? && title.update(steam_app_id: app.app_id)
  end

  private
    def by_same_company?(app)
      ours = [ title.publisher, title.developer ].compact_blank.map { |name| self.class.comparable(name) }
      app.companies.map { |name| self.class.comparable(name) }.any? { |theirs| ours.any? { |our| theirs.include?(our) || our.include?(theirs) } }
    end
end
