class PagesController < ApplicationController
  include ShowPage

  def show
    show_page(params[:slug])
  end

  def terms
    @terms = website.terms_and_conditions
  end

  def sitemap
    pages = Page.sitemap.select(:id, :slug, :updated_at)
    products = Product.where(active: true).select(:id, :slug, :updated_at)
    @collections = [pages, products]
    @other_urls = [new_enquiry_path, terms_path].map { |path| website.url + path }

    respond_to do |format|
      format.xml { render layout: false }
    end
  end
end
