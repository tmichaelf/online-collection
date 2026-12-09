# Michael's letter on the home page: why the archive exists, in his own words. The text is
# his, kept word for word, so edit it here rather than rewording it in the template.
class CuratorLetterComponent < ApplicationComponent
  OPENING = "Remember when you bought a piece of software once, and it was yours? I do.".freeze

  PARAGRAPHS = [
    "I remember when PC games came in gloriously oversized cardboard boxes, accompanied by thick manuals, foldout maps, reference cards, and the occasional handwritten note from the developers. There was something wonderful about bringing a new world home, unpacking it, and having something tangible to show for it long after the computer had been turned off.",
    "As a software engineer, I have an enormous appreciation for how far technology has come. We have gained a great deal, but I would be blind not to recognize how much we have lost along the way. Ownership, permanence, and something of the craftsmanship that once surrounded the distribution of software.",
    "This website exists primarily as a love letter to those days. To the artists, writers, and engineers who filled those cardboard boxes with entire worlds, and to an era of computing that I miss dearly."
  ].freeze

  CLOSING = "Some things are worth keeping.".freeze
  SIGNATURE = "-Fretts".freeze

  private
    def opening = OPENING
    def paragraphs = PARAGRAPHS
    def closing = CLOSING
    def signature = SIGNATURE
end
