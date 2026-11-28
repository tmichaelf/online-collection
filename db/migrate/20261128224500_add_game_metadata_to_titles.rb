class AddGameMetadataToTitles < ActiveRecord::Migration[8.1]
  def change
    change_table :titles, bulk: true do |t|
      t.text :storyline
      t.text :alternative_names
      t.string :themes
      t.string :game_modes
      t.string :player_perspectives
      t.string :engine
      t.string :designers
      t.string :composers
      t.integer :critic_score
      t.integer :critic_review_count
    end
  end
end
