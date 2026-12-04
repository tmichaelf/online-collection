# A computer in a collector's collection, such as the Packard Bell that ran their first big box
# games. It belongs to one collector, who alone can change it (superadmins can too), and like the
# rest of their collection everyone can see it. The hardware fields are free text because
# machines of the era were upgraded and built from parts in every combination.
class Computer < ApplicationRecord
  PHOTO_CONTENT_TYPES = %w[ image/jpeg image/png image/gif image/webp ].freeze
  PHOTO_MAX_BYTES = 10.megabytes

  # The spec sheet on the computer's page, in the order a build sheet lists it. Fields that are
  # text areas take one entry per line, such as each drive or expansion card.
  HARDWARE = {
    cpu: "Processor",
    motherboard: "Motherboard",
    memory: "Memory",
    graphics: "Graphics",
    sound: "Sound",
    storage: "Storage",
    drives: "Drives",
    expansion_cards: "Expansion cards",
    network: "Network & modem",
    ports: "Ports",
    display: "Display",
    operating_system: "Operating system"
  }.freeze
  MULTILINE_HARDWARE = %i[ storage drives expansion_cards ports ].freeze

  belongs_to :user

  # The collector's own story of the machine, shown to everyone on its page.
  has_rich_text :notes
  has_one_attached :photo do |photo|
    photo.variant :card, resize_to_limit: [ 640, 640, { export_profile: "srgb" } ], format: :webp
    photo.variant :display, resize_to_limit: [ 1600, 1600, { export_profile: "srgb" } ], format: :webp
  end

  enum :form_factor, {
    desktop: "desktop",
    tower: "tower",
    all_in_one: "all_in_one",
    laptop: "laptop",
    other: "other"
  }, validate: true, prefix: true

  enum :status, {
    working: "working",
    partly_working: "partly_working",
    needs_repair: "needs_repair",
    untested: "untested"
  }, validate: true

  attribute :remove_photo, :boolean, default: false

  normalizes :name, with: ->(name) { name.squish }

  validates :name, presence: true, length: { maximum: 120 }
  validates :release_year, numericality: { only_integer: true, in: 1970..2100 }, allow_nil: true
  validate :photo_is_a_small_image

  # "Remove photo" on the form, unless a new photo replaces it anyway.
  before_validation { self.photo = nil if remove_photo && !attachment_changes["photo"] }

  # What the admin computer list's filters may search on. Ransack only searches what is listed here.
  def self.ransackable_attributes(_auth_object = nil) = %w[ name manufacturer status release_year ]
  def self.ransackable_associations(_auth_object = nil) = %w[ user ]

  scope :by_name, -> { order(Arel.sql("LOWER(computers.name)"), :id) }

  def self.form_factor_label(form_factor) = form_factor.to_s == "all_in_one" ? "All-in-one" : form_factor.to_s.humanize
  def self.status_label(status) = status.to_s.humanize

  # What the computer's page and card show under its name, such as "Packard Bell · 1994 · Desktop".
  def byline
    [ manufacturer, release_year, self.class.form_factor_label(form_factor) ].compact_blank.join(" · ")
  end

  # The filled-in hardware fields as label => value, multi-line ones split into lists.
  def hardware
    HARDWARE.filter_map do |field, label|
      value = self[field].to_s.strip
      next if value.blank?

      [ label, MULTILINE_HARDWARE.include?(field) ? value.lines.map(&:strip).compact_blank : value ]
    end.to_h
  end

  private
    def photo_is_a_small_image
      return unless attachment_changes["photo"] && photo.attached?

      if !photo.blob.content_type.in?(PHOTO_CONTENT_TYPES)
        errors.add(:photo, "must be a JPEG, PNG, GIF or WebP picture")
      elsif photo.blob.byte_size > PHOTO_MAX_BYTES
        errors.add(:photo, "must be #{PHOTO_MAX_BYTES / 1.megabyte} MB or smaller")
      end
    end
end
