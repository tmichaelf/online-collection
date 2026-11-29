class Admin::TitlesController < Admin::BaseController
  before_action :set_title, only: %i[ edit update destroy ]

  def index
    @need = params[:needs].presence_in(Title::NEEDS)
    @titles = Title.alphabetical.needing(@need).with_attached_faces.with_rich_text_admin_notes
  end

  def new
    @title = Title.new
  end

  def create
    @title = Title.new(title_params)

    if @title.save
      redirect_to edit_admin_title_path(@title), flash: { title_added: true }
    else
      render :new, status: :unprocessable_content
    end
  end

  def edit
  end

  def update
    if @title.update(title_params)
      redirect_to edit_admin_title_path(@title), notice: "Title saved."
    else
      render :edit, status: :unprocessable_content
    end
  end

  def destroy
    if @title.destroy
      redirect_to admin_titles_path, notice: "#{@title.name} was deleted.", status: :see_other
    else
      redirect_to edit_admin_title_path(@title), alert: @title.errors.full_messages.to_sentence, status: :see_other
    end
  end

  private
    def set_title
      @title = Title.find(params.expect(:id))
    end

    def title_params
      params.expect(title: [
        :name, :publisher, :developer, :release_year, :released_on, :series, :genre, :platform, :description,
        :edition, :product_code, :media, :box_contents, :system_requirements,
        :storyline, :alternative_names, :themes, :game_modes, :player_perspectives, :engine, :designers, :composers,
        :critic_score, :critic_review_count,
        :wikidata_id, :igdb_url, :wikipedia_url,
        :box_width_mm, :box_height_mm, :box_depth_mm,
        :admin_notes,
        *Title::SCANNED_FACES.map { |face| Title.face_attribute(face) }
      ])
    end
end
