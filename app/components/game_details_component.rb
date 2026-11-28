# How the game plays and who designed and scored it, for the title page's archive notes.
# Genre, developer and publisher already sit in the catalogue entry beside the viewer.
class GameDetailsComponent < ApplicationComponent
  def initialize(title:)
    @title = title
  end

  def render?
    gameplay.compact_blank.any? || credits.compact_blank.any?
  end

  def call
    safe_join([
      render(ArchiveSectionComponent.new(heading: "Gameplay")) { render FactsComponent.new(gameplay) },
      render(ArchiveSectionComponent.new(heading: "Credits")) { render FactsComponent.new(credits) }
    ])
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
