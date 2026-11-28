# How the game plays and who designed and scored it, under the catalogue entry on the title page.
# Genre, developer and publisher already sit in the catalogue entry beside the viewer.
class GameDetailsComponent < ApplicationComponent
  def initialize(title:)
    @title = title
  end

  def render?
    gameplay.compact_blank.any? || credits.compact_blank.any?
  end

  def call
    safe_join({ "Gameplay" => gameplay, "Credits" => credits }.filter_map do |heading, facts|
      next if facts.compact_blank.empty?

      safe_join([ tag.h3(heading, class: "game-details__heading"), render(FactsComponent.new(facts)) ])
    end)
  end

  private
    attr_reader :title

    def gameplay
      {
        "Themes" => title.themes,
        "Modes" => title.game_modes,
        "Perspective" => title.player_perspectives,
        "Engine" => title.engine
      }
    end

    def credits
      {
        "Design" => title.designers,
        "Music" => title.composers
      }
    end
end
