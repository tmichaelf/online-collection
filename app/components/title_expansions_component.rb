# The shelf of a game's expansions on its title page. A base game shows its expansions;
# an expansion shows its base game first, then the base game's other expansions.
class TitleExpansionsComponent < ApplicationComponent
  def initialize(title:)
    @title = title
    @family = title.expansion_family
  end

  def render?
    @family.any?
  end

  def call
    tag.section class: "title-expansions", aria: { labelledby: "expansions-heading" } do
      safe_join([
        tag.h2(heading, id: "expansions-heading"),
        tag.ul(class: "title-grid title-expansions__grid") do
          safe_join(@family.map do |title|
            tag.li(class: "title-expansions__item") do
              safe_join([ render(TitleCardComponent.new(title: title)), role(title) ])
            end
          end)
        end
      ])
    end
  end

  private
    def heading
      @title.expansion? ? "#{@title.base_title.name} and its expansions" : "Expansions"
    end

    # On an expansion's page the base game is named under its card. Expansions need no
    # caption: their covers are already tagged.
    def role(title)
      tag.p("Base game", class: "title-expansions__role") unless title.expansion?
    end
end
