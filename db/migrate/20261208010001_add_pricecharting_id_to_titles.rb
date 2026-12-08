# The title's product on PriceCharting, such as "pc-games/ultima-vii-the-black-gate", so price
# refreshes fetch the same game every time instead of searching for it again.
class AddPricechartingIdToTitles < ActiveRecord::Migration[8.1]
  def change
    add_column :titles, :pricecharting_id, :string
  end
end
