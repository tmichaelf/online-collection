# Other titles from the same series, developer or publisher, as a shelf of title cards.
class RelatedTitlesComponent < ApplicationComponent
  # Only titles the viewer can see are shown: see Title::Visibility.
  def initialize(title:, viewer: nil, limit: 6)
    @related = title.related_titles(limit: limit, among: Title.visible_to(viewer))
  end

  def render?
    @related.any?
  end

  def call
    tag.section class: "related-titles", aria: { labelledby: "related-titles-heading" } do
      safe_join([
        tag.h2("Related titles", id: "related-titles-heading"),
        tag.ul(class: "title-grid related-titles__grid") do
          safe_join(@related.map do |title, reason|
            tag.li(class: "related-titles__item") do
              safe_join([ render(TitleCardComponent.new(title: title)), tag.p(reason, class: "related-titles__reason") ])
            end
          end)
        end
      ])
    end
  end
end
