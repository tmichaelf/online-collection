# The archive's to-do list: what each title still needs before its record is complete,
# so the admin dashboard can count the gaps and the admin title list can show them.
module Title::Upkeep
  extend ActiveSupport::Concern

  DETAIL_FIELDS = %i[ release_year publisher developer genre platform description ].freeze
  MEASUREMENTS = %i[ box_width_mm box_height_mm box_depth_mm ].freeze
  REFERENCES = %i[ wikipedia_url igdb_url wikidata_id ].freeze

  # Everything a title can still need, from photos of each side to the details on its record,
  # a PriceCharting game to price it from, plus admin notes, which are reminders of work left to do on a title. A flip-up cover with
  # only one of its two photos needs the other before the 3D box can open it.
  NEEDS = [ "photos", *Title::BoxFaces::FACES, "flip_up_cover", *DETAIL_FIELDS.map(&:to_s), "measurements", "references", "pricecharting", "notes" ].freeze

  included do
    scope :needing, ->(need) {
      case need.to_s
      when "photos" then where.not(id: photographed_title_ids(Title::BoxFaces::FACES))
      when *Title::BoxFaces::FACES then where.not(id: photographed_title_ids([ need ]))
      when "flip_up_cover" then where(id: half_photographed_title_ids(Title::BoxFaces::FLIP_COVER_FACES[:up]))
      when *DETAIL_FIELDS.map(&:to_s) then where(need => [ nil, "" ])
      when "measurements" then where(MEASUREMENTS.map { |field| arel_table[field].eq(nil) }.inject(:or))
      when "references" then where(REFERENCES.index_with(nil))
      when "pricecharting" then where(pricecharting_id: nil)
      when "notes" then where(id: ActionText::RichText.where(record_type: base_class.name, name: "admin_notes").where.not(body: [ nil, "" ]).select(:record_id))
      else all
      end
    }
  end

  class_methods do
    # What the admin title list calls the titles with a need.
    def need_label(need)
      case need.to_s
      when "photos" then "Missing box photos"
      when *Title::BoxFaces::FACES then "No #{face_label(need).downcase} photo"
      when "flip_up_cover" then "Flip-up cover missing a photo"
      when "measurements" then "Box not measured"
      when "references" then "No reference links"
      when "pricecharting" then "Not linked to PriceCharting"
      when "notes" then "Admin notes"
      else "No #{human_attribute_name(need).downcase}"
      end
    end

    # How many titles have each need, as need => count.
    def need_counts
      NEEDS.index_with { |need| needing(need).count }
    end

    # Ids of the titles that have a photo of every one of the given faces.
    def photographed_title_ids(faces)
      ActiveStorage::Attachment
        .where(record_type: base_class.name, name: faces.map { |face| face_attribute(face).to_s })
        .group(:record_id)
        .having("COUNT(DISTINCT active_storage_attachments.name) = ?", faces.size)
        .select(:record_id)
    end

    # Ids of the titles that have a photo of some, but not all, of the given faces.
    def half_photographed_title_ids(faces)
      ActiveStorage::Attachment
        .where(record_type: base_class.name, name: faces.map { |face| face_attribute(face).to_s })
        .group(:record_id)
        .having("COUNT(DISTINCT active_storage_attachments.name) < ?", faces.size)
        .select(:record_id)
    end
  end
end
