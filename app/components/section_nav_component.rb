# The "On this page" jump links down the left of a long page, such as a title page or the
# admin title form. Give it the page's sections as [id, label] pairs, in page order; a nil
# entry is skipped, so a view can leave out sections it isn't showing. The list stays in view
# as the page scrolls and marks the section being read (section_nav_controller.js).
# On phones it becomes a strip of links that scrolls sideways along the top of the screen.
#
# Wrap the nav and the page in a .section-nav-layout element to put them side by side.
class SectionNavComponent < ApplicationComponent
  def initialize(links:, label: "On this page")
    @links = links.compact
    @label = label
  end

  def render?
    @links.many?
  end

  def call
    tag.nav class: "section-nav", aria: { label: @label }, data: { controller: "section-nav" } do
      safe_join([
        tag.p(@label, class: "section-nav__heading", aria: { hidden: true }),
        tag.ol(class: "section-nav__list", data: { section_nav_target: "list" }) do
          safe_join(@links.map { |id, label| item(id, label) })
        end
      ])
    end
  end

  private
    # Turbo stays out of the jump, which the browser makes within the page.
    def item(id, label)
      tag.li class: "section-nav__item" do
        link_to label, "##{id}", class: "section-nav__link", data: { section_nav_target: "link", action: "section-nav#follow", turbo: false }
      end
    end
end
