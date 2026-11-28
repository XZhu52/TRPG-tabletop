# Shared checks for uploaded pictures (avatars, maps, clue handouts)
module ImageUpload
  extend ActiveSupport::Concern

  ALLOWED_TYPES = ["image/png", "image/jpeg", "image/gif", "image/webp"]
  MAX_BYTES = 5.megabytes

  class_methods do
    def validates_image_upload(attachment_name)
      validate do
        attached = self.public_send(attachment_name)

        if attached.attached?
          if !ALLOWED_TYPES.include?(attached.blob.content_type)
            self.errors.add(attachment_name, "must be a PNG, JPEG, GIF, or WebP image")
          elsif attached.blob.byte_size > MAX_BYTES
            self.errors.add(attachment_name, "must be smaller than 5 MB")
          end
        end
      end
    end
  end
end
