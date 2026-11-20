class ProductsController < ApplicationController
  include ShowPage

  # Shows a product at /product/<slug>.
  #
  # An inactive product is shown only to administrators, so they can preview
  # it. When no product has the slug, a page with the same path is tried.
  def show
    @product = Product.find_by(slug: params[:slug])

    if @product && (@product.active? || administrator_signed_in?)
      @title = @product.page_title.presence || "#{@product.name} at #{website.name}"
      @description = @product.meta_description
      @no_index = !@product.active?
      @canonical_url = @product.url
    elsif @product
      not_found
    else
      show_page("product/#{params[:slug]}")
    end
  end

  # Permanently redirects an old /products/<id>-<name> URL to the product's
  # slug URL. A page with the same path is tried if there's no such product.
  def redirect_old_url
    product = Product.find_by(id: params[:id].to_i) if params[:id].match?(/\A\d+(-|\z)/)
    if product
      redirect_to product.path, status: :moved_permanently
    else
      show_page("products/#{params[:id]}")
    end
  end

  def google_data_feed
    @products = Product.for_google
  end
end
