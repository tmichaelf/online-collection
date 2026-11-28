# The archival record of each face's scan: pixel size, resolution against the measured box,
# and the master file kept. Helps anyone judge how faithful the 3D box and zoom views are.
class ScanRecordComponent < ApplicationComponent
  FORMATS = { "image/tiff" => "TIFF", "image/jpeg" => "JPEG", "image/png" => "PNG", "image/webp" => "WebP" }.freeze

  def initialize(title:)
    @title = title
    @scans = title.face_scans
  end

  def render?
    @scans.any?
  end

  private
    attr_reader :title, :scans

    def box_size
      case title.box_dimensions_source
      when :measured then "#{title.box_dimensions.values_at(:width, :height, :depth).join(' × ')} mm (width × height × depth)"
      when :photographed then "Not measured yet. The 3D box takes its proportions from the photos."
      else "Not measured yet. The 3D box uses typical big box proportions."
      end
    end

    def pixels(scan)
      scan.width ? "#{number_with_delimiter scan.width} × #{number_with_delimiter scan.height}" : "Not analysed yet"
    end

    def resolution(scan)
      scan.dpi ? "#{number_with_delimiter scan.dpi} ppi" : "Needs box size"
    end

    # The untouched master as uploaded, sent as an attachment rather than shown in the browser.
    def download_path(scan)
      helpers.rails_blob_path(scan.blob, disposition: "attachment")
    end

    def file_format(scan)
      FORMATS.fetch(scan.content_type, scan.content_type)
    end
end
