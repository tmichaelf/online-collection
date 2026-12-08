# The PC games a PriceCharting search found, for the Find on PriceCharting page: each with how
# closely its name matches the title's, its edition, a button to preview its prices and a button
# to link it. The page renders it first, and the live search (Admin::Titles::PricechartingSearchesController)
# renders it again into the same Turbo Frame as the query changes.
class Admin::PricechartingResultsComponent < ApplicationComponent
  FRAME = "pricecharting_results"
  LIMIT = 20

  def initialize(title:, query:, candidates:, failed: false)
    @title = title
    @query = query
    @candidates = candidates.first(LIMIT)
    @failed = failed
  end

  attr_reader :title, :query, :candidates

  def failed? = @failed.present?

  # Scrappa's reason, when it gave one.
  def failure_reason = (@failed if @failed.is_a?(String))

  def best
    @best ||= PriceGuide::PriceCharting.best_match(title, candidates)
  end

  def linked?(product) = product.id == title.pricecharting_id

  def percent(product) = PriceGuide::PriceCharting.match_percent(title, product)

  def match_level(product)
    case percent(product)
    when 90.. then "strong"
    when 75.. then "good"
    when 50.. then "weak"
    else "poor"
    end
  end

  # "Ultima VII The Black Gate" and "Big Box" from "Ultima VII The Black Gate [Big Box]".
  def name_parts(product)
    variant = PriceGuide::Names.variant(product.name)
    [ product.name.sub(/\s*\[[^\]]*\]\s*/, " ").squish, variant.presence ]
  end

  # IGDB's box cover for the game, when IGDB keys are set and IGDB has a game with a close enough
  # name among its matches for the query (or the title's own name).
  def cover_url(product)
    name, = name_parts(product)
    game = covers.max_by { |candidate| PriceGuide::Names.similarity(name, candidate.name) }
    game.cover_url if game && PriceGuide::Names.similarity(name, game.name) >= PriceGuide::Names::MATCH
  end

  def covers?
    covers.any?
  end

  def covers
    @covers ||= candidates.empty? ? [] : [ query, title.name ].compact_blank.uniq.flat_map { |term| GameMetadata.covers(term) }.uniq(&:id)
  end

  def preview_frame(product) = "pricecharting_preview_#{product.id.parameterize}"
end
