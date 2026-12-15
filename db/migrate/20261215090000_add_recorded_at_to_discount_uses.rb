class AddRecordedAtToDiscountUses < ActiveRecord::Migration[8.1]
  def change
    add_column :discount_uses, :recorded_at, :datetime
  end
end
