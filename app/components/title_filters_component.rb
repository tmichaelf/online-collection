class TitleFiltersComponent < ApplicationComponent
  def initialize(filters:, options:)
    @filters = filters
    @options = options
  end

  private
    attr_reader :filters, :options

    # Whether any select is narrowing or sorting the shelves.
    def filtering?
      filters.values_at(:publisher, :genre, :platform, :decade, :sort).any?(&:present?)
    end

    def decade_options
      options[:decades].map { |decade| [ "#{decade}s", decade ] }
    end

    def sort_options
      Title::SORTS.invert.to_a
    end
end
