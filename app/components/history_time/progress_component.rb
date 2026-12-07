# How much of a publication's run a collector holds: "You own 34 of 120 issues", with a bronze
# gauge that fills holo blue. A Turbo Stream replaces it when the collector ticks an issue off.
class HistoryTime::ProgressComponent < ApplicationComponent
  def initialize(publication:, progress:, owner: nil)
    @publication = publication
    @progress = progress
    @owner = owner
  end

  def call
    tag.div id: dom_id(@publication, :progress), class: [ "issue-progress", { "issue-progress--complete": @progress.complete? } ] do
      safe_join([
        tag.p(class: "issue-progress__text") do
          safe_join([ sentence, " ", tag.span("#{@progress.percent}%", class: "issue-progress__percent") ])
        end,
        tag.div(class: "issue-progress__gauge", role: "progressbar", aria: { label: "#{@publication.name} issues owned", valuemin: 0, valuemax: @progress.total, valuenow: @progress.owned }) do
          tag.span(class: "issue-progress__fill", style: "width: #{@progress.percent}%")
        end
      ])
    end
  end

  private
    # "You own 34 of 120 issues.", or "alice owns ..." on someone else's tracker.
    def sentence
      issues = helpers.pluralize(@progress.total, "issue")
      if @progress.complete?
        @owner ? "#{@owner} has all #{issues}." : "You have all #{issues}."
      else
        "#{@owner ? "#{@owner} owns" : 'You own'} #{@progress.owned} of #{issues}."
      end
    end
end
