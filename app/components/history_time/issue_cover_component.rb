# An issue's cover photo, or its number glowing in an empty frame until the cover is imported.
# Shares the box cover's look (.box-cover), so issues stand on the same shelves as the boxes.
class HistoryTime::IssueCoverComponent < ApplicationComponent
  def initialize(issue:, variant: :thumb, lazy: true)
    @issue = issue
    @variant = variant
    @lazy = lazy
  end

  def call
    if @issue.cover.attached?
      image_tag @issue.cover.variant(@variant), alt: "Cover of #{@issue.name}", class: "box-cover issue-cover", loading: (@lazy ? "lazy" : nil)
    else
      tag.div @issue.number, class: "box-cover box-cover--placeholder issue-cover", aria: { hidden: true }
    end
  end
end
