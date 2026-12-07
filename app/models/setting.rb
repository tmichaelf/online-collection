# The site's settings, kept in one row and changed by superadmins on the admin Settings page.
class Setting < ApplicationRecord
  # Which titles the public archive shows. Superadmins always see every title, so they can
  # keep working on the ones still waiting for photos.
  enum :title_visibility, {
    every_title: "every_title",
    photographed: "photographed",
    fully_photographed: "fully_photographed"
  }, validate: true

  TITLE_VISIBILITY_LABELS = {
    "every_title" => "Every title",
    "photographed" => "Only titles with at least one box photo",
    "fully_photographed" => "Only titles with all six sides photographed"
  }.freeze

  def self.instance
    first || create!
  rescue ActiveRecord::RecordNotUnique
    first!
  end

  def self.title_visibility_options
    TITLE_VISIBILITY_LABELS.invert.to_a
  end
end
