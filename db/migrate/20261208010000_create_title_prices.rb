# What a title sells for, one row per source and condition: a PriceCharting guide value for a
# complete boxed copy, the going rate on eBay for a sealed one, or a value the superadmin typed
# in by hand. Amounts are whole cents so sums and comparisons never meet floating point.
class CreateTitlePrices < ActiveRecord::Migration[8.1]
  def change
    create_table :title_prices do |t|
      t.references :title, null: false, foreign_key: true
      t.string :source, null: false
      t.string :condition, null: false
      t.integer :amount_cents, null: false
      t.string :currency, null: false, default: "USD"
      t.string :url
      # How many sales or listings the amount was worked out from, when the source says.
      t.integer :sample_size
      t.datetime :checked_at, null: false

      t.timestamps
    end

    add_index :title_prices, %i[ title_id source condition ], unique: true
  end
end
