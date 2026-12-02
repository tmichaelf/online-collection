# Searches the Steam store, through the Steam Web API's store search, for games a title might
# still be sold as. It only finds store pages; game details come from IGDB and Wikidata.
#
# The search works without a key, but the Web API key is sent when one is set:
#
#   bin/rails credentials:edit   # then add:
#   steam:
#     web:
#       api_key: ...
#
# or set STEAM_WEB_API_KEY in the environment.
module GameMetadata::Steam
  SEARCH_URL = "https://api.steampowered.com/IStoreQueryService/SearchSuggestions/v1/"
  GAME = 0 # Store item types: 0 is a game, 4 is DLC, and so on.

  # One game on the Steam store.
  App = Data.define(:app_id, :name, :publishers, :developers) do
    def url = "https://store.steampowered.com/app/#{app_id}/"
    def companies = publishers + developers
  end

  class << self
    def search(query, limit: 10)
      return [] if query.to_s.strip.length < 2

      Rails.cache.fetch([ "game_metadata", "steam", :search, query.downcase, limit ], expires_in: GameMetadata::CACHE_TTL) do
        response = connection.get(SEARCH_URL, params: { key: api_key, input_json: input_json(query, limit) }.compact)
        response.dig("response", "store_items").to_a.select { |item| item["type"] == GAME && item["visible"] != false }.map { |item| build(item) }
      end
    end

    private
      def api_key
        Rails.application.credentials.dig(:steam, :web, :api_key).presence || ENV["STEAM_WEB_API_KEY"].presence
      end

      def input_json(query, limit)
        {
          search_term: query.strip, max_results: limit,
          context: { language: "english", country_code: "US" },
          data_request: { include_basic_info: true }
        }.to_json
      end

      def build(item)
        App.new(
          app_id: item.fetch("appid") { item.fetch("id") },
          name: item.fetch("name"),
          publishers: names(item, "publishers"),
          developers: names(item, "developers")
        )
      end

      def names(item, role)
        item.dig("basic_info", role).to_a.filter_map { |company| company["name"] }
      end

      def connection
        GameMetadata::Connection.new
      end
  end
end
