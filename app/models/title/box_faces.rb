# The six scanned sides of a title's box, the inside of its opening front cover
# when it has one, and the box proportions worked out from them.
module Title::BoxFaces
  extend ActiveSupport::Concern

  FACES = %w[ front back top bottom left right ].freeze

  # Many big boxes have a front cover that opens. Most open sideways like a book, hinged
  # on the left edge: inner_left is the back of the opened cover and inner_right the panel
  # it reveals. Some flip up, hinged on the top edge: inner_top is the back of the lifted
  # cover and inner_bottom the panel below it. All are optional and don't count towards
  # a complete set of box photos.
  FLIP_COVER_FACES = {
    side: %w[ inner_left inner_right ].freeze,
    up: %w[ inner_top inner_bottom ].freeze
  }.freeze
  COVER_FACES = FLIP_COVER_FACES.values.flatten.freeze

  # Every photo a title can have, in the order the archive shows them.
  SCANNED_FACES = (FACES + COVER_FACES).freeze
  CONTENT_TYPES = %w[ image/jpeg image/png image/webp image/tiff ].freeze
  FILE_EXTENSIONS = %w[ .jpg .jpeg .png .webp .tif .tiff ].freeze

  # Room for a 600 DPI, 48-bit flatbed scan of a whole box face (around 230 MB
  # uncompressed for a 9 x 11.5 inch front) with headroom for bigger boxes.
  MAX_FILE_SIZE = 500.megabytes

  # The uploaded file is kept untouched as the archival master; the site only
  # ever serves these variants. Each is converted from the scan's embedded colour
  # profile (Adobe RGB, 16-bit and so on) to 8-bit sRGB so browsers show true colour.
  #
  # :detail is the zoomable copy for the 3D viewer and full-size view. A 4096px
  # long edge is the largest texture every WebGL GPU, phones included, is
  # guaranteed to accept, and still holds about 350 DPI of a big box front.
  VARIANTS = {
    thumb: { resize_to_limit: [ 320, 320, { export_profile: "srgb" } ], format: :webp },
    display: { resize_to_limit: [ 1600, 1600, { export_profile: "srgb" } ], format: :webp },
    detail: { resize_to_limit: [ 4096, 4096, { export_profile: "srgb" } ], format: :jpeg,
              saver: { quality: 90, interlace: true, optimize_coding: true, strip: true } }
  }.freeze

  # What the archive knows about one face's scan, for the title page's scan record.
  # Pixel sizes are known once Active Storage has analysed the upload, and the
  # resolution only when the box has been measured.
  Scan = Data.define(:face, :label, :blob, :filename, :content_type, :byte_size, :width, :height, :dpi)

  # Typical big box proportions, used until there are photos or measurements to go on.
  DEFAULT_DIMENSIONS = { width: 230, height: 290, depth: 60 }.freeze

  included do
    SCANNED_FACES.each do |face|
      has_one_attached :"#{face}_image" do |attachable|
        VARIANTS.each { |name, transformations| attachable.variant name, **transformations, preprocessed: true }
      end
    end

    validate :box_face_images_are_acceptable

    scope :with_attached_faces, -> { includes(SCANNED_FACES.map { |face| { "#{face}_image_attachment": :blob } }) }
    # Just enough to tell whether and how each title's cover opens (flip_cover) without a
    # query per title, for lists of titles.
    scope :with_cover_face_attachments, -> { includes(COVER_FACES.map { |face| :"#{face}_image_attachment" }) }
    # Titles whose 3D box opens: any photo of the inside of a book-style cover, or both
    # photos of a flip-up one.
    scope :with_flip_cover, -> { where(id: side_flip_cover_title_ids).or(where(id: up_flip_cover_title_ids)) }
    scope :with_flip_up_cover, -> { where(id: up_flip_cover_title_ids) }
    # Titles with a photo of the given face, such as with_face_photo("left") for the spine wall.
    scope :with_face_photo, ->(face) {
      where(id: ActiveStorage::Attachment.where(record_type: base_class.name, name: face_attribute(face).to_s).select(:record_id))
    }
  end

  class_methods do
    def face_attribute(face)
      :"#{face}_image"
    end

    def side_flip_cover_title_ids
      ActiveStorage::Attachment.where(record_type: base_class.name, name: FLIP_COVER_FACES[:side].map { |face| face_attribute(face).to_s }).select(:record_id)
    end

    def up_flip_cover_title_ids
      ActiveStorage::Attachment
        .where(record_type: base_class.name, name: FLIP_COVER_FACES[:up].map { |face| face_attribute(face).to_s })
        .group(:record_id)
        .having("COUNT(DISTINCT active_storage_attachments.name) = ?", FLIP_COVER_FACES[:up].size)
        .select(:record_id)
    end

    def face_label(face)
      { "left" => "Left side", "right" => "Right side" }.fetch(face) { face.humanize }
    end
  end

  def face_image(face)
    public_send(self.class.face_attribute(face))
  end

  # Every attached photo, the inside of the cover included.
  def attached_faces
    SCANNED_FACES.select { |face| face_image(face).attached? }
  end

  # Sides of the box still to be photographed. The inside of a cover is never missing,
  # since most boxes don't open.
  def missing_faces
    FACES - attached_faces
  end

  # How the 3D box's front cover opens to show what's inside: :up once both photos of a
  # flip-up cover are in, :side with either photo of a book-style cover, otherwise nil.
  # A title with both sets opens upwards, since the flip-up pair is only used deliberately.
  def flip_cover
    if FLIP_COVER_FACES[:up].all? { |face| face_image(face).attached? } then :up
    elsif FLIP_COVER_FACES[:side].any? { |face| face_image(face).attached? } then :side
    end
  end

  def flip_cover?
    flip_cover.present?
  end

  # The photos the 3D box uses: the sides, plus the inside of the cover that opens.
  def viewer_faces
    attached_faces & (FACES + FLIP_COVER_FACES.fetch(flip_cover, []))
  end

  def face_scans
    attached_faces.map do |face|
      blob = face_image(face).blob
      size = image_size(face_image(face))
      Scan.new(face: face, label: self.class.face_label(face), blob: blob, filename: blob.filename.to_s, content_type: blob.content_type,
        byte_size: blob.byte_size, width: size&.dig(:width), height: size&.dig(:height), dpi: scan_resolution(face, size))
    end
  end

  # Where box_dimensions came from: :measured, :photographed or :typical.
  def box_dimensions_source
    if measured_dimensions then :measured
    elsif photographed_dimensions then :photographed
    else :typical
    end
  end

  # Box size in millimetres when measured, otherwise proportions derived from the
  # front and side photos, otherwise the typical proportions of its box format.
  def box_dimensions
    measured_dimensions || photographed_dimensions || typical_box_dimensions
  end

  private
    def measured_dimensions
      return unless box_width_mm && box_height_mm && box_depth_mm

      { width: box_width_mm, height: box_height_mm, depth: box_depth_mm }
    end

    def photographed_dimensions
      front = image_size(front_image)
      return unless front

      side = image_size(left_image) || image_size(right_image)
      depth = side ? (side[:width] * front[:height].to_f / side[:height]).round : (front[:height] * typical_box_dimensions[:depth].to_f / typical_box_dimensions[:height]).round

      { width: front[:width], height: front[:height], depth: depth }
    end

    # Pixels per inch along the scan's long edge, measured against the box's real size.
    def scan_resolution(face, size)
      box = measured_dimensions
      return unless box && size

      long_edge_mm = face.in?(%w[ top bottom ]) ? [ box[:width], box[:depth] ].max : [ box[:height], face.in?(%w[ left right ]) ? box[:depth] : box[:width] ].max
      ([ size[:width], size[:height] ].max * 25.4 / long_edge_mm).round
    end

    def image_size(image)
      return unless image.attached? && image.blob.analyzed?

      width, height = image.blob.metadata.values_at("width", "height")
      { width: width, height: height } if width.to_i.positive? && height.to_i.positive?
    end

    def box_face_images_are_acceptable
      SCANNED_FACES.each do |face|
        attribute = self.class.face_attribute(face)
        image = face_image(face)
        next unless image.attached? && attachment_changes.key?(attribute.to_s)

        errors.add(attribute, "must be a JPEG, PNG, WebP or TIFF image") unless image.blob.content_type.in?(CONTENT_TYPES)
        errors.add(attribute, "must be smaller than #{MAX_FILE_SIZE / 1.megabyte} MB") if image.blob.byte_size > MAX_FILE_SIZE
      end
    end
end
