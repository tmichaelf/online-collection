# A computer's photo, or a drawn beige-box outline when the collector hasn't added one yet.
class ComputerPhotoComponent < ApplicationComponent
  def initialize(computer:, variant: :card)
    @computer = computer
    @variant = variant
  end

  def call
    if @computer.photo.attached?
      image_tag @computer.photo.variant(@variant), alt: "Photo of #{@computer.name}", class: "computer-photo", loading: "lazy"
    else
      tag.div(placeholder, class: "computer-photo computer-photo--placeholder", aria: { hidden: true })
    end
  end

  private
    # A desktop case under a CRT monitor, drawn in the archive's thin holo lines.
    def placeholder
      tag.svg(viewBox: "0 0 120 90", fill: "none", stroke: "currentColor", "stroke-width": 1.5, "stroke-linejoin": "round", focusable: "false") do
        safe_join([
          tag.rect(x: 30, y: 8, width: 60, height: 46, rx: 3),
          tag.rect(x: 37, y: 14, width: 46, height: 33, rx: 2, opacity: 0.6),
          tag.path(d: "M50 54h20l3 6H47Z"),
          tag.rect(x: 16, y: 60, width: 88, height: 20, rx: 2),
          tag.path(d: "M24 67h26M24 73h26", opacity: 0.7),
          tag.circle(cx: 92, cy: 70, r: 3),
          tag.path(d: "M76 70h8", opacity: 0.7)
        ])
      end
    end
end
