# What collectors have written about a title, such as "You can start to see mechanics from the
# later games take shape here". Each note is signed by its collector, and everyone can read them.
class CollectorNotesComponent < ApplicationComponent
  def initialize(title:)
    @items = title.collection_items.with_rich_text_notes.includes(:user)
      .select { |item| item.notes.present? }
      .sort_by { |item| item.user.username.downcase }
  end

  def render?
    @items.any?
  end

  def call
    tag.div class: "collector-notes" do
      safe_join(@items.map { |item| note(item) })
    end
  end

  private
    def note(item)
      tag.figure class: "collector-notes__note" do
        safe_join([
          tag.blockquote(item.notes, class: "collector-notes__body"),
          tag.figcaption(class: "collector-notes__byline") do
            safe_join([ link_to(item.user.username, helpers.collector_path(item.user.username), class: "collector-notes__collector"), render(ConditionBadgeComponent.new(condition: item.condition)) ])
          end
        ])
      end
    end
end
