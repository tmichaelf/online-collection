# Michael's letter on the home page: why the archive exists, in his own words. The text is
# his, kept word for word, so edit it here rather than rewording it in the template.
class CuratorLetterComponent < ApplicationComponent
  PARAGRAPHS = [
    "I miss the days when you could get a surprising amount of enjoyment out of a PC game before you’d even installed it.",
    "There was the ritual of reading the back of the box half a dozen times on the ride home, poring over a wonderfully thick manual, and unfolding a map that was invariably a little larger than the desk you had to put it on. There were reference cards, cloth maps, little trinkets, and occasionally even a handwritten note from the developers. Somebody, somewhere, had given a great deal of thought to what it would feel like to open that box.",
    "As a software engineer, I have an enormous appreciation for how far we’ve come. But I’d be blind to ignore how much we’ve lost along the way. I miss buying a piece of software once and owning it. I miss the permanence of a physical collection and the craftsmanship that went into even the most incidental things tucked inside those boxes.",
    "This little corner of the internet is my love letter to the big box era of PC gaming, to the artists, writers, and engineers who managed to fit entire worlds into gloriously oversized cardboard boxes, and to anyone who still has a hard time walking past one in a secondhand shop."
  ].freeze

  CLOSING = "Some things are worth keeping.".freeze
  SIGNATURE = "— Fretts".freeze

  private
    def paragraphs = PARAGRAPHS
    def closing = CLOSING
    def signature = SIGNATURE
end
