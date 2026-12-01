# Only signed-in accounts may create direct uploads; see DirectUploadAccess.
Rails.application.config.to_prepare do
  ActiveStorage::DirectUploadsController.include DirectUploadAccess
end
