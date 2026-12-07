# One issue on a magazine tracker: its number in a small engraved tile, lit holo blue when owned.
# On the collector's own tracker the tile is a toggle; for everyone else it links to the issue.
class HistoryTime::TrackerIssueComponent < ApplicationComponent
  def initialize(issue:, publication:, owned:, editable:)
    @issue = issue
    @publication = publication
    @owned = owned
    @editable = editable
  end

  def call
    tag.li id: dom_id(@issue, :tracker), class: [ "tracker-issue", { "tracker-issue--owned": @owned } ] do
      @editable ? toggle : link
    end
  end

  private
    def toggle
      button_to helpers.history_time_publication_issue_copy_path(@publication, @issue), method: (@owned ? :delete : :post),
          class: "tracker-issue__tile", title: @issue.headline, aria: { pressed: @owned.to_s, label: "#{@issue.name}: #{@owned ? 'owned' : 'missing'}" } do
        @issue.number
      end
    end

    def link
      link_to @issue.number, helpers.history_time_publication_issue_path(@publication, @issue),
        class: "tracker-issue__tile", title: @issue.headline, aria: { label: "#{@issue.name}: #{@owned ? 'owned' : 'missing'}" }
    end
end
