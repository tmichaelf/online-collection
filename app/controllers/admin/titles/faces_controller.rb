class Admin::Titles::FacesController < Admin::BaseController
  include TitleScoped

  def destroy
    face = Title::SCANNED_FACES.find { |name| name == params[:face] } or raise ActiveRecord::RecordNotFound

    @title.face_image(face).purge_later
    redirect_to edit_admin_title_path(@title), notice: "Removed the #{Title.face_label(face).downcase} photo.", status: :see_other
  end
end
