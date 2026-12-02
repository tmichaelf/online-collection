# A shelf of History Time issues under a bronze plaque, such as "Volume XVII" or a publication's
# name. It wears the title shelf's styles (.title-shelf), so both wings of the archive match.
class HistoryTime::IssueShelfComponent < ApplicationComponent
  def initialize(label:, issues:, publication:)
    @label = label
    @issues = issues
    @publication = publication
  end

  def render?
    @issues.any?
  end

  def call
    tag.section class: "title-shelf issue-shelf", aria: { labelledby: heading_id } do
      safe_join([
        tag.h2(tag.span(@label, class: "title-shelf__plaque"), id: heading_id, class: "title-shelf__label"),
        tag.div(class: "title-grid title-shelf__titles issue-shelf__issues") do
          render HistoryTime::IssueCardComponent.with_collection(@issues, publication: @publication)
        end
      ])
    end
  end

  private
    def heading_id
      "shelf-#{@publication.slug}-#{@label.parameterize}"
    end
end
