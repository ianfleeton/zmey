class RequireUniqueProductSlugs < ActiveRecord::Migration[8.1]
  class MigrationProduct < ActiveRecord::Base
    self.table_name = "products"
  end

  def up
    taken = Set.new(MigrationProduct.where.not(slug: [nil, ""]).pluck(:slug))
    MigrationProduct.where(slug: [nil, ""]).find_each do |product|
      base = product.name.to_s.parameterize.presence || "product"
      slug = base
      slug = "#{base}-#{product.id}" if taken.include?(slug)
      taken << slug
      product.update_columns(slug: slug)
    end

    remove_index :products, :slug
    change_column_null :products, :slug, false
    add_index :products, :slug, unique: true
  end

  def down
    remove_index :products, :slug
    change_column_null :products, :slug, true
    add_index :products, :slug
  end
end
