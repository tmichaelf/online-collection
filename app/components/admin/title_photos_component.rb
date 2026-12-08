# The Photos section of the admin title form: the bulk upload strip, then one tab each for
# the six box sides, the inside of a sideways opening cover and the inside of a flip-up cover.
# The tabs only hide panels, so every photo slot stays in the form: bulk upload can fill
# a slot on a tab that isn't showing, and all of them upload when the form is saved.
class Admin::TitlePhotosComponent < ApplicationComponent
  Tab = Data.define(:id, :label, :faces, :hint)

  TABS = [
    Tab.new(id: "title-box-photos", label: "Box photos", faces: Title::FACES,
      hint: "Add a photo or scan of each side of the box. JPEG, PNG, WebP or TIFF, up to %{max_mb} MB each. " \
            "The file you upload is kept untouched as the archive copy, and the site shows a large sRGB JPEG made from it."),
    Tab.new(id: "title-side-cover", label: "Opening cover", faces: Title::FLIP_COVER_FACES[:side],
      hint: "Optional, for boxes whose front cover opens like a book. Inner left is the back of the opened cover, " \
            "and inner right is the panel behind it. With either one, the 3D box gets an Open cover button."),
    Tab.new(id: "title-flip-up-cover", label: "Flip-up cover", faces: Title::FLIP_COVER_FACES[:up],
      hint: "Optional, for boxes whose front cover lifts upwards, hinged on its top edge. Inner top is the back of " \
            "the lifted cover, photographed the way up it reads when open, and inner bottom is the panel below it. " \
            "Once both are in, the 3D box's cover flips up instead of opening sideways.")
  ].freeze

  def initialize(form:)
    @form = form
  end

  private
    attr_reader :form

    def title
      form.object
    end

    def tabs
      TABS
    end

    def hint(tab)
      format(tab.hint, max_mb: Title::MAX_FILE_SIZE / 1.megabyte)
    end

    def photo_count(tab)
      tab.faces.count { |face| title.face_image(face).attached? }
    end

    # A save that failed on a photo opens on the tab holding that photo.
    def selected_tab
      tabs.find { |tab| tab.faces.any? { |face| title.errors.include?(Title.face_attribute(face)) } } || tabs.first
    end
end
