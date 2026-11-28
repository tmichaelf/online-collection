# Other titles in the archive worth looking at from a title's page: the rest of its
# series first, then more by the same developer, then more from the same publisher.
module Title::Related
  extend ActiveSupport::Concern

  RELATIONS = {
    series: "Same series",
    developer: "Same developer",
    publisher: "Same publisher"
  }.freeze

  # [ title, reason ] pairs, closest relation first, then by release within each.
  def related_titles(limit: 6)
    RELATIONS.each_with_object({}) do |(attribute, reason), related|
      break related if related.size >= limit
      next if self[attribute].blank?

      Title.where(attribute => self[attribute]).where.not(id: [ id, *related.keys.map(&:id) ])
        .order(Arel.sql("release_year IS NULL"), :release_year, :name)
        .limit(limit - related.size)
        .with_attached_front_image
        .each { |title| related[title] = reason }
    end.to_a
  end
end
