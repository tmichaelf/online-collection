# IGDB (igdb.com, run by Twitch) has the most complete data for old PC games: separate publisher
# and developer credits, genres, platforms and a summary. It needs a free Twitch developer app:
#
#   bin/rails credentials:edit   # then add:
#   igdb:
#     client_id: ...
#     client_secret: ...
#
# or set IGDB_CLIENT_ID and IGDB_CLIENT_SECRET in the environment.
module GameMetadata::Igdb
  API_URL = "https://api.igdb.com/v4"
  TOKEN_URL = "https://id.twitch.tv/oauth2/token"

  # Computer platforms only, so console ports don't crowd out the boxed PC release:
  # DOS, Windows, Mac, Linux, Amiga, Commodore 64 and Atari ST. Obscure entries often have
  # no platforms listed at all, so those are kept too.
  PLATFORM_IDS = [ 13, 6, 14, 3, 16, 15, 63 ].freeze

  # Box covers are served from IGDB's image CDN by image id; cover_small_2x is 180x256, sharp at thumbnail size.
  COVER_URL = "https://images.igdb.com/igdb/image/upload/t_cover_small_2x/%s.jpg"

  SEARCH_FIELDS = "name, cover.image_id, first_release_date, platforms.name, involved_companies.company.name, involved_companies.publisher, involved_companies.developer"
  DETAIL_FIELDS = "name, cover.image_id, summary, url, first_release_date, genres.name, platforms.name, collections.name, franchises.name, " \
    "websites.url, involved_companies.company.name, involved_companies.developer, involved_companies.publisher, " \
    "storyline, alternative_names.name, themes.name, game_modes.name, player_perspectives.name, game_engines.name, " \
    "aggregated_rating, aggregated_rating_count"

  class << self
    def key = "igdb"
    def label = "IGDB"

    def available?
      client_id.present? && client_secret.present?
    end

    def search(query)
      games = request("games", <<~APICALYPSE)
        search "#{query.delete('"\\')}";
        fields #{SEARCH_FIELDS};
        where platforms = (#{PLATFORM_IDS.join(",")}) | platforms = null;
        limit 10;
      APICALYPSE

      games.map { |game| build(game, hint: hint_for(game)) }
    end

    def find(id)
      raise GameMetadata::NotFound, "Not an IGDB id: #{id.inspect}" unless id.to_s.match?(/\A\d+\z/)

      details request("games", "fields #{DETAIL_FIELDS}; where id = #{id};").first || raise(GameMetadata::NotFound, "IGDB has no game #{id}")
    end

    # Full details for the game at an igdb.com/games/<slug> link, as stored on a title.
    def find_by_url(url)
      slug = url.to_s[%r{igdb\.com/games/([^/?#\s]+)}, 1]
      raise GameMetadata::NotFound, "Not an IGDB link: #{url.inspect}" if slug.blank?

      slug = CGI.unescape(slug).delete('"\\')
      details request("games", %(fields #{DETAIL_FIELDS}; where slug = "#{slug}";)).first || raise(GameMetadata::NotFound, "IGDB has no game #{slug}")
    end

    def reset_access_token
      @access_token = nil
    end

    private
      def details(game)
        build game,
          publisher: companies(game, "publisher").join(Title::Companies::SEPARATOR).presence,
          developer: companies(game, "developer").join(Title::Companies::SEPARATOR).presence,
          genre: game.fetch("genres", []).first&.fetch("name")&.sub(/\s*\(.*\)\z/, ""),
          platform: GameMetadata::Platforms.pick(platform_names(game)),
          description: game["summary"],
          url: game["url"],
          igdb_url: game["url"],
          released_on: (Time.at(game["first_release_date"]).utc.to_date if game["first_release_date"]),
          series: [ *game["collections"], *game["franchises"] ].filter_map { |group| group["name"] }.first,
          storyline: game["storyline"],
          alternative_names: names(game, "alternative_names"),
          themes: names(game, "themes"),
          game_modes: names(game, "game_modes"),
          player_perspectives: names(game, "player_perspectives"),
          engine: names(game, "game_engines").first,
          critic_score: game["aggregated_rating"]&.round,
          critic_review_count: game["aggregated_rating_count"],
          wikipedia_url: website_urls(game).find { |url| url.match?(%r{\Ahttps://en\.wikipedia\.org/wiki/}) },
          steam_app_id: website_urls(game).filter_map { |url| url[%r{\Ahttps://store\.steampowered\.com/app/(\d+)}, 1] }.first&.to_i
      end

      def client_id
        Rails.application.credentials.dig(:igdb, :client_id) || ENV["IGDB_CLIENT_ID"]
      end

      def client_secret
        Rails.application.credentials.dig(:igdb, :client_secret) || ENV["IGDB_CLIENT_SECRET"]
      end

      def request(endpoint, body, retried: false)
        connection.post "#{API_URL}/#{endpoint}", body:, headers: { "Client-ID" => client_id, "Authorization" => "Bearer #{access_token}" }
      rescue GameMetadata::Connection::Unauthorized
        raise if retried
        reset_access_token
        request(endpoint, body, retried: true)
      end

      # App access tokens last about two months, so one is kept in memory until it nears expiry.
      def access_token
        @access_token = nil if @access_token && @access_token[:expires_at].past?
        @access_token ||= begin
          response = connection.post(TOKEN_URL, form: { client_id:, client_secret:, grant_type: "client_credentials" })
          { value: response.fetch("access_token"), expires_at: (response.fetch("expires_in").to_i - 300).seconds.from_now }
        end
        @access_token[:value]
      end

      def connection
        GameMetadata::Connection.new
      end

      def build(game, **details)
        GameMetadata::Game.new(id: "#{key}-#{game.fetch("id")}", source: label, name: game.fetch("name"), release_year: release_year(game),
          cover_url: cover_url(game), **details)
      end

      def cover_url(game)
        image_id = game.dig("cover", "image_id").to_s
        format(COVER_URL, image_id) if image_id.match?(/\A\w+\z/)
      end

      def release_year(game)
        Time.at(game["first_release_date"]).utc.year if game["first_release_date"]
      end

      def companies(game, role)
        game.fetch("involved_companies", []).select { |credit| credit[role] }.filter_map { |credit| credit.dig("company", "name")&.squish }.uniq
      end

      def names(game, field)
        game.fetch(field, []).filter_map { |item| item["name"] }
      end

      def website_urls(game)
        game.fetch("websites", []).filter_map { |site| site["url"] }
      end

      def platform_names(game)
        game.fetch("platforms", []).filter_map { |platform| platform["name"] }
      end

      # "Published by LucasArts · Developed by LucasArts · MS-DOS", naming every credited company.
      def hint_for(game)
        publishers, developers = companies(game, "publisher"), companies(game, "developer")
        [
          ("Published by #{publishers.to_sentence}" if publishers.any?),
          ("Developed by #{developers.to_sentence}" if developers.any?),
          GameMetadata::Platforms.pick(platform_names(game))
        ].compact.join(" · ").presence
      end
  end
end
