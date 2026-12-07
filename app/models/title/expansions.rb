# Expansions are big box titles of their own, each with its own scans and owners, that add
# to a base game (Ultima VII's Forge of Virtue, Wing Commander's Secret Missions). A base
# game has many expansions; an expansion belongs to one base game and has none of its own.
module Title::Expansions
  extend ActiveSupport::Concern

  included do
    belongs_to :base_title, class_name: "Title", optional: true, inverse_of: :expansions
    # Deleting a base game keeps its expansions in the archive as titles of their own.
    has_many :expansions, -> { order(Arel.sql("release_year IS NULL"), :release_year, :name) },
      class_name: "Title", foreign_key: :base_title_id, inverse_of: :base_title, dependent: :nullify

    validate :base_title_is_a_base_game, if: :base_title

    scope :base_games, -> { where(base_title_id: nil) }
  end

  def expansion?
    base_title_id.present?
  end

  # The titles an admin can pick as this title's base game: any base game but itself.
  def base_title_options
    Title.base_games.where.not(id: id).alphabetical
  end

  # The base game and every expansion of it, other than this title, in the order shown on
  # the title page: the base game first, then its expansions by release. Only those among the
  # given titles are included (such as only those the visitor can see).
  def expansion_family(among: Title.all)
    base = base_title || self
    family = [ base, *base.expansions.with_attached_front_image ].without(self)
    included = among.where(id: family.map(&:id)).ids
    family.select { |title| title.id.in?(included) }
  end

  private
    def base_title_is_a_base_game
      if base_title == self
        errors.add(:base_title, "can't be the title itself")
      elsif base_title.expansion?
        errors.add(:base_title, "is itself an expansion of #{base_title.base_title.name}")
      elsif persisted? && expansions.exists?
        errors.add(:base_title, "can't be set, because this title has expansions of its own")
      end
    end
end
