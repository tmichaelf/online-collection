# The signed-in collector's toggle for an issue on its page: "Add to my magazines" marks it owned,
# and once it's owned the same spot takes it off again. A Turbo Stream swaps it in place.
class HistoryTime::CopyButtonComponent < ApplicationComponent
  def initialize(issue:, owned:)
    @issue = issue
    @owned = owned
  end

  def call
    tag.div id: dom_id(@issue, :copy_button), class: "copy-button" do
      if @owned
        button_to path, method: :delete, class: "copy-button__button copy-button__button--owned", aria: { label: "Remove #{@issue.name} from my magazines" } do
          safe_join([ check, tag.span("In my magazines", class: "copy-button__label"), tag.span("Remove", class: "copy-button__action") ])
        end
      else
        button_to path, class: "copy-button__button", aria: { label: "Add #{@issue.name} to my magazines" } do
          safe_join([ check, tag.span("I own this issue", class: "copy-button__label") ])
        end
      end
    end
  end

  private
    def path
      helpers.history_time_publication_issue_copy_path(@issue.publication, @issue)
    end

    def check
      tag.svg(class: "copy-button__icon", viewBox: "0 0 16 16", aria: { hidden: true }, focusable: "false") do
        safe_join([ tag.rect(x: "1.5", y: "1.5", width: "13", height: "13", rx: "2"), tag.path(d: "M4.5 8.2l2.3 2.3 4.7-5") ])
      end
    end
end
