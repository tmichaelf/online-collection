# Every change to a title's catalogue record is kept by PaperTrail (see Title), so an admin can
# see who changed what and when on the title's history page, and on the admin's list of
# recent changes to all titles (deleted titles included).
module Title::History
  extend ActiveSupport::Concern

  included do
    # Photos and admin notes live in their own tables and aren't kept here. Touches (a new photo
    # touches the title) only bump updated_at, so they aren't versions of the record either.
    has_paper_trail on: %i[ create update destroy ], ignore: %i[ updated_at ], skip: %i[ searchable ]
  end

  class_methods do
    # Changes to every title, newest first, as Title::Change.
    def changes_log
      PaperTrail::Version.where(item_type: name).order(created_at: :desc, id: :desc)
    end
  end

  # This title's changes, newest first.
  def change_log
    versions.reorder(created_at: :desc, id: :desc)
  end
end
