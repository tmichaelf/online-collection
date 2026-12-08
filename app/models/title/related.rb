# Other titles in the archive worth looking at from a title's page: the rest of its
# series first, then more by the same developer, then more from the same publisher.
# The title's base game and expansions have their own shelf, so they are left out here.
module Title::Related
  extend ActiveSupport::Concern

  RELATIONS = {
    series: "Same series",
    developer: "Same developer",
    publisher: "Same publisher"
  }.freeze

  # [ title, reason ] pairs, closest relation first, then by release within each, picked from
  # among the given titles (such as only those the visitor can see).
  def related_titles(limit: 6, among: Title.all)
    shown_elsewhere = [ id, *expansion_family.map(&:id) ]

    RELATIONS.each_with_object({}) do |(attribute, reason), related|
      break related if related.size >= limit
      next if self[attribute].blank?

      among.merge(sharing(attribute)).where.not(id: [ *shown_elsewhere, *related.keys.map(&:id) ])
        .order(Arel.sql("release_year IS NULL"), :release_year, :name)
        .limit(limit - related.size)
        .with_attached_front_image
        .each { |title| related[title] = reason }
    end.to_a
  end

  private
    # Titles with the same series, or crediting any of this title's developers or publishers.
    def sharing(attribute)
      return Title.where(attribute => self[attribute]) if attribute == :series

      self.class.company_names(self[attribute]).map { |company| Title.crediting(attribute, company) }.reduce(:or)
    end
end
