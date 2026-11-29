# The archive's to-do list: what each title still needs before its record is complete,
# so the admin dashboard can count the gaps and the admin title list can show them.
module Title::Upkeep
  extend ActiveSupport::Concern

  DETAIL_FIELDS = %i[ release_year publisher developer genre platform description ].freeze
  MEASUREMENTS = %i[ box_width_mm box_height_mm box_depth_mm ].freeze
  REFERENCES = %i[ wikipedia_url igdb_url wikidata_id ].freeze

  # Everything a title can still need, from photos of each side to the details on its record,
  # plus admin notes, which are reminders of work left to do on a title.
  NEEDS = [ "photos", *Title::BoxFaces::FACES, *DETAIL_FIELDS.map(&:to_s), "measurements", "references", "notes" ].freeze

  included do
    scope :needing, ->(need) {
      case need.to_s
      when "photos" then where.not(id: photographed_title_ids(Title::BoxFaces::FACES))
      when *Title::BoxFaces::FACES then where.not(id: photographed_title_ids([ need ]))
      when *DETAIL_FIELDS.map(&:to_s) then where(need => [ nil, "" ])
      when "measurements" then where(MEASUREMENTS.map { |field| arel_table[field].eq(nil) }.inject(:or))
      when "references" then where(REFERENCES.index_with(nil))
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
      when "measurements" then "Box not measured"
      when "references" then "No reference links"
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
  end
end
