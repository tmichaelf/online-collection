# Locks down Active Storage's direct upload endpoint (POST /rails/active_storage/direct_uploads),
# which Rails leaves open to anyone. Without this, a visitor who never signed in could create
# blobs and fill the disk. Mixed into ActiveStorage::DirectUploadsController by
# config/initializers/active_storage.rb.
#
# Superadmins upload box scans, which can be TIFF masters of hundreds of megabytes. Collectors
# only attach pictures to their notes, so they get images of up to COLLECTOR_MAX_BYTES.
module DirectUploadAccess
  extend ActiveSupport::Concern

  COLLECTOR_CONTENT_TYPES = %w[ image/jpeg image/png image/gif image/webp ].freeze
  COLLECTOR_MAX_BYTES = 10.megabytes

  included do
    before_action :authenticate_user!
    before_action :limit_collector_uploads
  end

  private
    def limit_collector_uploads
      return if current_user.superadmin?

      blob = params.expect(blob: %i[ content_type byte_size ])
      unless blob[:content_type].in?(COLLECTOR_CONTENT_TYPES) && blob[:byte_size].to_i.between?(1, COLLECTOR_MAX_BYTES)
        render json: { error: "Notes can hold JPEG, PNG, GIF or WebP pictures of up to #{COLLECTOR_MAX_BYTES / 1.megabyte} MB." },
          status: :unprocessable_content
      end
    end
end
