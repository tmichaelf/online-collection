# The tabs on a collector's public pages: what they hold, what they're looking for, the
# History Time magazines and the computers they own.
class CollectorNavComponent < ApplicationComponent
  # The viewer decides which titles count: see Title::Visibility.
  def initialize(collector:, current:, viewer: nil)
    @collector = collector
    @current = current
    @viewer = viewer
  end

  def call
    tag.nav class: "collector-nav", aria: { label: "#{@collector.username}'s pages" } do
      safe_join([
        tab(:collection, "Collection", @collector.collection_items.where(title: visible_titles).count, helpers.collector_path(@collector)),
        tab(:wantlist, "Wantlist", @collector.wants.where(title: visible_titles).count, helpers.collector_wantlist_path(@collector)),
        tab(:magazines, "Magazines", @collector.history_time_copies.size, helpers.collector_magazines_path(@collector)),
        tab(:computers, "Computers", @collector.computers.size, helpers.collector_computers_path(@collector))
      ])
    end
  end

  private
    # The counts match the shelves below them, which leave out titles hidden from visitors.
    def visible_titles
      Title.visible_to(@viewer)
    end

    def tab(name, label, count, path)
      link_to path, class: [ "collector-nav__tab", { "collector-nav__tab--current": @current == name } ], aria: { current: (@current == name ? "page" : nil) } do
        safe_join([ label, " ", tag.span(count, class: "collector-nav__count") ])
      end
    end
end
