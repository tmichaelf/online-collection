# Turns the platform names each source uses into the ones the archive uses, and picks the
# one a big box most likely shipped for when a game came out on several.
module GameMetadata::Platforms
  NAMES = {
    "DOS" => "MS-DOS",
    "PC DOS" => "MS-DOS",
    "PC (Microsoft Windows)" => "Windows",
    "Microsoft Windows" => "Windows",
    "Mac" => "Mac",
    "classic Mac OS" => "Mac",
    "macOS" => "Mac",
    "Amiga" => "Amiga",
    "Commodore 64" => "Commodore 64",
    "Commodore C64/128/MAX" => "Commodore 64",
    "Atari ST/STE" => "Atari ST",
    "Atari ST" => "Atari ST",
    "Linux" => "Linux"
  }.freeze

  PREFERRED = [ "MS-DOS", "Windows", "Mac", "Amiga", "Atari ST", "Commodore 64", "Linux" ].freeze

  def self.pick(names)
    platforms = names.compact_blank.map { |name| NAMES.fetch(name, name) }.uniq
    PREFERRED.find { |platform| platforms.include?(platform) } || platforms.first
  end
end
