# Which titles visitors can see, following the Settings page: every title, or only those
# with box photos. Superadmins see every title wherever they look, so a title waiting for
# its photos can still be worked on from its public page.
module Title::Visibility
  extend ActiveSupport::Concern

  class_methods do
    def visible_to(user)
      return all if user&.superadmin?

      case Setting.instance.title_visibility
      when "photographed" then where(id: any_side_photographed_title_ids)
      when "fully_photographed" then where(id: photographed_title_ids(Title::BoxFaces::FACES))
      else all
      end
    end

    # Ids of the titles with a photo of at least one side of the box. Photos of the inside
    # of an opening cover don't count, since they can't stand in for the box.
    def any_side_photographed_title_ids
      ActiveStorage::Attachment
        .where(record_type: base_class.name, name: Title::BoxFaces::FACES.map { |face| face_attribute(face).to_s })
        .select(:record_id)
    end
  end

  def visible_to?(user)
    self.class.visible_to(user).exists?(id)
  end
end
