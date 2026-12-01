# The signed-in collector's Want toggle for a title they don't own: "Want" puts it on their
# wantlist, and once it's there the same spot takes it off again. On the wantlist itself, where
# every title is wanted, +removing+ makes the button just say "Remove".
class WantButtonComponent < ApplicationComponent
  def initialize(title:, wanted:, removing: false)
    @title = title
    @wanted = wanted || removing
    @removing = removing
  end

  def call
    if @wanted
      button_to helpers.title_want_path(@title), method: :delete, class: [ "want-button", (@removing ? "want-button--remove" : "want-button--wanted") ], aria: { label: "Remove #{@title.name} from my wantlist" } do
        if @removing
          tag.span("Remove", class: "want-button__label")
        else
          safe_join([ star, tag.span("On wantlist", class: "want-button__label"), tag.span("Remove", class: "want-button__action") ])
        end
      end
    else
      button_to helpers.title_want_path(@title), class: "want-button", aria: { label: "Add #{@title.name} to my wantlist" } do
        safe_join([ star, tag.span("Want", class: "want-button__label") ])
      end
    end
  end

  private
    def star
      tag.svg(class: "want-button__icon", viewBox: "0 0 16 16", aria: { hidden: true }, focusable: "false") do
        tag.path(d: "M8 1.5l1.9 4 4.4.5-3.3 3 .9 4.4L8 11.2l-3.9 2.2.9-4.4-3.3-3 4.4-.5z")
      end
    end
end
