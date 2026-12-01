class CollectionItem < ApplicationRecord
  belongs_to :user
  belongs_to :title

  # The collector's own commentary on the game or their copy, shown to everyone on the title page.
  has_rich_text :notes

  enum :condition, {
    sealed: "sealed",
    complete: "complete",
    incomplete: "incomplete",
    box_only: "box_only"
  }, validate: true

  validates :title_id, uniqueness: { scope: :user_id, message: "is already in this collection" }

  # Finding a title you wanted takes it off your wantlist.
  after_create :fulfil_want

  scope :by_title_name, -> { joins(:title).order("titles.name") }

  private
    def fulfil_want
      user.wants.where(title: title).delete_all
    end
end
