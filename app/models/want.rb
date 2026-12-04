# A title a collector is looking for and doesn't own yet. Their wantlist is every Want they hold,
# public like their collection. Adding the title to their collection takes it off (CollectionItem).
class Want < ApplicationRecord
  belongs_to :user
  belongs_to :title

  validates :title_id, uniqueness: { scope: :user_id, message: "is already on this wantlist" }
  validate :title_not_collected, on: :create

  scope :by_title_name, -> { joins(:title).order("titles.name") }

  private
    def title_not_collected
      errors.add(:title, "is already in this collection") if user && title && user.collection_items.exists?(title: title)
    end
end
