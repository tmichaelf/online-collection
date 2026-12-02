# Links out to the game's entries in public databases and its Steam store page, set by hand or by the metadata lookup.
class TitleReferencesComponent < ApplicationComponent
  def initialize(title:)
    @title = title
  end

  def render?
    @title.reference_links.any?
  end

  def call
    tag.nav class: "title-references", aria: { label: "Read more elsewhere" } do
      safe_join([
        tag.span("Read more", class: "title-references__label"),
        *@title.reference_links.map { |label, url| link_to(label, url, class: "title-references__link", rel: "noopener external", target: "_blank") }
      ])
    end
  end
end
