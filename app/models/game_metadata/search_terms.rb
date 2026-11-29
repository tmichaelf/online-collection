# What to search the game databases for, given the name as printed on a box.
#
# Box names carry words the databases leave out: a publisher's possessive ("Scholastic's ..."),
# packaging ("Bonus Pack", "Series 2", "CD-ROM") and edition words. Sources search the name
# as typed first, then the core name with those stripped, so a compilation that no database
# lists still turns up the games in it.
class GameMetadata::SearchTerms
  POSSESSIVE_PREFIX = /\A[[:alnum:]&.\- ]{2,30}?['’]s\s+(?=\S)/
  PACKAGING = /
    \b(?:
      (?:bonus|value|super|mega|combo|triple|double|twin|multi|special|deluxe)\s+pack |
      (?:series|volume|vol\.?|set|disc|disk|cd)\s*(?:\d+|[ivx]+)\b |
      cd-?rom | compilation | collection | anthology | bundle | box\s+set | pack |
      (?:special|collector['’]?s|deluxe|limited|gold|platinum|premium|complete|anniversary|classic|budget)\s+edition |
      edition
    )
  /xi
  MINIMUM_LENGTH = 2

  def self.for(query) = new(query).to_a

  def initialize(query)
    @query = query.to_s.squish
  end

  # The name as typed, then the core name when it differs.
  def to_a
    [ query, core ].compact_blank.uniq { |term| term.downcase }
  end

  def core
    name = without_possessive_prefix(query)
    name = name.gsub(/[(\[].*?[)\]]/, " ").gsub(PACKAGING, " ")
    name = name.gsub(/[,:;\-–—]+(?=\s|\z)/, " ").squish.sub(/[\s,:;\-–—]+\z/, "")
    name if name.length >= MINIMUM_LENGTH
  end

  private
    attr_reader :query

    # "Scholastic's The Magic School Bus" loses its publisher, but "Baldur's Gate" and
    # "Assassin's Creed II" keep their names: only a "The ..." or three-word rest is stripped.
    def without_possessive_prefix(name)
      rest = name.sub(POSSESSIVE_PREFIX, "")
      return name if rest == name
      rest.match?(/\Athe\s/i) || rest.split.size >= 3 ? rest : name
    end
end
