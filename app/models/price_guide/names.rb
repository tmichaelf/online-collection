# Compares a box's name with how price sites list the game. PriceCharting drops a leading "The"
# ("Elder Scrolls IV: Oblivion"), puts editions in brackets ("Diablo [Big Box]") and keeps or
# drops punctuation as it likes ("S.T.A.L.K.E.R."); sellers add platform and packaging words.
module PriceGuide::Names
  # Words that say what kind of copy it is rather than which game.
  NOISE = %w[ the a an pc dos ms ibm windows win cd rom cdrom big box boxed edition version game computer ].to_set.freeze
  MATCH = 0.75

  module_function

  # The words that name the game, normalised: "The Elder Scrolls IV: Oblivion [Big Box]" is
  # ["elder", "scrolls", "4", "oblivion"].
  def words(name)
    text = I18n.transliterate(name.to_s.delete("™®©")).downcase
    text = text.gsub(/[\[(].*?[\])]/, " ").gsub(/(?<=\b[a-z])\.(?=[a-z]\b)/, "").delete("'’").gsub("&", " and ")
    text.gsub(/[^a-z0-9]+/, " ").split.map { |word| Title::SteamLink::ROMAN.fetch(word, word) }.reject { |word| NOISE.include?(word) }
  end

  # How alike two names are, from 0 to 1: 1 when they name the game with the same words, less
  # for each word only one of them has.
  def similarity(ours, theirs)
    ours = words(ours)
    theirs = words(theirs)
    return 0.0 if ours.empty? || theirs.empty?
    return 1.0 if ours == theirs

    shared = (ours & theirs).size
    2.0 * shared / (ours.uniq.size + theirs.uniq.size)
  end

  # Whether every word of the game's name turns up in a seller's listing title.
  def mentions?(listing_title, name)
    wanted = words(name)
    wanted.any? && (wanted - words(listing_title)).empty?
  end

  # The bracketed part of a listed name, such as "Big Box" in "Diablo [Big Box]".
  def variant(name)
    name.to_s[/\[([^\]]+)\]/, 1].to_s.strip
  end
end
