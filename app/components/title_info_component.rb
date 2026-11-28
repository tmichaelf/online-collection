# The panel beside the 3D viewer. "Details" (the catalogue entry, links out, gameplay and
# credits) shows first; the box photos sit behind a second tab. Each tab has its own
# URL fragment (#details, #box-photos) so a link can open the photos directly.
# Without JavaScript both panels simply show one after the other.
class TitleInfoComponent < ApplicationComponent
  def initialize(title:)
    @title = title
  end

  private
    attr_reader :title

    def tabs
      { "details" => "Details", "box-photos" => "Box photos" }.select { |id, _| id == "details" || box_photos? }
    end

    def box_photos?
      title.attached_faces.any?
    end
end
