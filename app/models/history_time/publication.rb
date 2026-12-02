# A magazine in the History Time archive, such as Ancient Warfare. Each one is a section of the
# archive with its own page listing every issue. They are created by the shop import
# (HistoryTime::ShopImport), which also says which of the publisher's products belong to each.
class HistoryTime::Publication < ApplicationRecord
  has_many :issues, dependent: :destroy

  validates :name, :publisher, presence: true
  validates :slug, presence: true, uniqueness: true, format: { with: /\A[a-z0-9-]+\z/ }
  validates :shop_product_type, presence: true, uniqueness: true

  scope :in_order, -> { order(:position, :name) }

  def to_param
    slug
  end

  def latest_issues(limit)
    issues.newest_first.with_attached_cover.limit(limit)
  end
end
