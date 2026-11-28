# Backs the typeahead on the new title form: index lists games matching what has been typed,
# and show returns one game's details as Title attributes for the form to fill in.
class Admin::GameLookupsController < Admin::BaseController
  layout false

  def index
    @query = params[:q].to_s.squish
    @games = GameMetadata.search(@query)
  rescue GameMetadata::Error
    @games = []
    @failed = true
  end

  def show
    game = GameMetadata.find(params.expect(:id))
    render json: { source: game.source, url: game.url, attributes: game.title_attributes }
  rescue GameMetadata::NotFound
    render json: { error: "That game couldn't be found." }, status: :not_found
  rescue GameMetadata::Error
    render json: { error: "The game database didn't answer. Try again, or fill in the details by hand." }, status: :bad_gateway
  end
end
