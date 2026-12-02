class AddSteamAppIdToTitles < ActiveRecord::Migration[8.1]
  def change
    add_column :titles, :steam_app_id, :integer
  end
end
