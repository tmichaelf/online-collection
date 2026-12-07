# A computer a collector owns, such as the family's old 486. Each one belongs to one collector,
# like their copies, and carries a hardware spec sheet: free text, since vintage machines were
# upgraded and built from parts in every combination.
class CreateComputers < ActiveRecord::Migration[8.1]
  def change
    create_table :computers do |t|
      t.references :user, null: false, foreign_key: true
      t.string :name, null: false
      t.string :manufacturer
      t.integer :release_year
      t.string :form_factor, null: false, default: "desktop"
      t.string :status, null: false, default: "working"
      t.string :serial_number
      t.date :acquired_on

      # Hardware
      t.string :cpu
      t.string :motherboard
      t.string :memory
      t.string :graphics
      t.string :sound
      t.text :storage
      t.text :drives
      t.text :expansion_cards
      t.string :network
      t.text :ports
      t.string :operating_system
      t.string :display

      t.timestamps
    end
  end
end
