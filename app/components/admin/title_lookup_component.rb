# The name field on the new title form, as a typeahead that searches game databases
# (GameMetadata) and fills in the rest of the form from the game picked.
class Admin::TitleLookupComponent < ApplicationComponent
  def initialize(form:)
    @form = form
  end

  private
    attr_reader :form

    def sources
      GameMetadata.sources.map(&:label).to_sentence
    end

    def igdb_missing?
      !GameMetadata::Igdb.available?
    end
end
