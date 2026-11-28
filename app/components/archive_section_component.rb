# A titled panel on the title page. Text given as +lines+ is shown as a list, one entry per
# line, which suits box contents and system requirements copied off the back of a box.
class ArchiveSectionComponent < ApplicationComponent
  def initialize(heading:, lines: nil, modifier: nil)
    @heading = heading
    @lines = lines.to_s.lines.map(&:strip).reject(&:blank?)
    @modifier = modifier
  end

  def render?
    content.present? || @lines.any?
  end

  def call
    tag.section class: [ "archive-section", ("archive-section--#{@modifier}" if @modifier) ], aria: { labelledby: heading_id } do
      safe_join([ tag.h2(@heading, id: heading_id, class: "archive-section__heading"), body ])
    end
  end

  private
    def body
      return content if content.present?

      tag.ul(class: "archive-section__list") { safe_join(@lines.map { |line| tag.li(line) }) }
    end

    def heading_id
      "section-#{@heading.parameterize}"
    end
end
