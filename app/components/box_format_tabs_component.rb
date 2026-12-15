# Tabs at the head of the title index that keep big boxes and small boxes on separate
# shelves, each with how many titles match the current search and filters. Switching keeps
# the search and filters and starts again at the first page.
class BoxFormatTabsComponent < ApplicationComponent
  # current is the format on the shelves; counts is Title.box_format_counts; filters the index's filters.
  def initialize(current:, counts:, filters:)
    @current = current
    @counts = counts
    @filters = filters
  end

  def call
    tag.nav class: "box-format-tabs", aria: { label: "Box format" } do
      safe_join(Title::BoxFormats::LABELS.keys.map { |format| tab(format) })
    end
  end

  private
    def tab(format)
      link_to helpers.titles_path(path_params(format)), class: "box-format-tabs__tab", aria: { current: ("page" if format == @current) } do
        safe_join([ Title.box_format_label(format).pluralize, tag.span(number_with_delimiter(@counts.fetch(format, 0)), class: "box-format-tabs__count") ], " ")
      end
    end

    # Big boxes are the index's default, so their link leaves the format out of the URL.
    def path_params(format)
      @filters.except("box_format").merge(format == Title::DEFAULT_SHELVED_FORMAT ? {} : { "box_format" => format })
    end
end
