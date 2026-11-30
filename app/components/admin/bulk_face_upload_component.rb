# One place on the title form to add many box photos at once, from a folder or a
# selection of files. Each file goes to the photo slot its name matches (front.tif to
# Front, inner_left.jpg to Inner left), so the per-face drop zones then preview, check
# and direct-upload it as if it had been chosen there.
class Admin::BulkFaceUploadComponent < ApplicationComponent
  private
    def faces
      Title::SCANNED_FACES
    end

    def accept
      (Title::CONTENT_TYPES + Title::FILE_EXTENSIONS).join(",")
    end
end
