# The little box with an opening cover drawn on the 3D viewer's Open cover button and on
# the badge of title cards whose box opens: the flap swings left for a book-style cover
# (:side) or lifts for a flip-up one (:up). The flap path carries a class so the viewer
# can swing it open.
class FlipCoverIconComponent < ApplicationComponent
  def initialize(direction:, flap_class: nil, size: 22)
    @direction = direction.to_sym
    @flap_class = flap_class
    @size = size
  end

  def call
    tag.svg(viewBox: "0 0 24 24", width: @size, height: @size, aria: { hidden: true }, focusable: "false") do
      safe_join([ outline, flap ])
    end
  end

  private
    PATHS = {
      side: { outline: "M12 4h8v16h-8z", flap: "M12 4 5 6.5v15L12 20z" },
      up: { outline: "M4 12h16v8H4z", flap: "M4 12 6.5 5h15L20 12z" }
    }.freeze

    def outline
      tag.path(d: PATHS.fetch(@direction)[:outline], fill: "none", stroke: "currentColor", "stroke-width": "1.6", "stroke-linejoin": "round")
    end

    def flap
      tag.path(class: @flap_class, d: PATHS.fetch(@direction)[:flap], fill: "currentColor", "fill-opacity": "0.25",
        stroke: "currentColor", "stroke-width": "1.6", "stroke-linejoin": "round")
    end
end
