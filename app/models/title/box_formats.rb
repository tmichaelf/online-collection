# The box a title came in. Through the 1980s and 1990s PC games were sold in big boxes; around
# the turn of the century publishers moved to smaller boxes (DVD-sized cardboard boxes and
# keep cases). The archive keeps the two apart: the title index shows one format at a time.
module Title::BoxFormats
  extend ActiveSupport::Concern

  LABELS = { "big_box" => "Big box", "small_box" => "Small box" }.freeze

  # Typical proportions of each format, for the 3D viewer of a box that is neither measured
  # nor photographed. Small boxes vary (cardboard boxes, keep cases); this is a common cardboard one.
  TYPICAL_DIMENSIONS = {
    "big_box" => Title::BoxFaces::DEFAULT_DIMENSIONS,
    "small_box" => { width: 190, height: 235, depth: 45 }.freeze
  }.freeze

  # What the title index shows when no format is picked: this is a big box archive first.
  DEFAULT_SHELVED_FORMAT = "big_box"

  included do
    enum :box_format, LABELS.keys.index_with(&:itself), validate: true
  end

  class_methods do
    def box_format_label(format)
      LABELS.fetch(format.to_s)
    end

    # [ label, value ] pairs for selects.
    def box_format_options
      LABELS.invert.to_a
    end
  end

  def box_format_label
    self.class.box_format_label(box_format)
  end

  def typical_box_dimensions
    TYPICAL_DIMENSIONS.fetch(box_format, Title::BoxFaces::DEFAULT_DIMENSIONS)
  end
end
