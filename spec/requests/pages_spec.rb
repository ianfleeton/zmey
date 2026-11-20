require "rails_helper"

RSpec.describe "Pages", type: :request do
  let!(:website) { FactoryBot.create(:website) }

  describe "GET sitemap.xml" do
    let(:parent) { FactoryBot.create(:page) }

    def sitemap_locs
      get "/sitemap.xml"
      Nokogiri::XML(response.body).remove_namespaces!.xpath("//loc").map(&:text)
    end

    it "includes active products and visible pages with their last change date" do
      product = FactoryBot.create(:product)
      page = FactoryBot.create(:page, parent: parent, updated_at: Time.zone.parse("2026-03-04 12:00"))
      expect(sitemap_locs).to include(product.url, page.url)
      expect(response.body).to include "<lastmod>2026-03-04</lastmod>"
    end

    it "leaves out inactive products, hidden, noindex, shortcut and top-level pages" do
      product = FactoryBot.create(:product, active: false)
      target = FactoryBot.create(:page, parent: parent)
      hidden = FactoryBot.create(:page, parent: parent, visible: false)
      no_index = FactoryBot.create(:page, parent: parent, no_index: true)
      shortcut = FactoryBot.create(:page, parent: parent, canonical_page: target)

      expect(sitemap_locs).not_to include(
        product.url, hidden.url, no_index.url, shortcut.url, parent.url
      )
    end

    it "lists the enquiry form and terms rather than dead URLs" do
      locs = sitemap_locs
      expect(locs).to include(website.url + "/enquiries/new", website.url + "/terms")
      expect(locs.grep(%r{/users/|/sessions/|/pages/terms|/basket})).to be_empty
    end
  end

  describe "canonical link" do
    it "points a page at its clean URL" do
      page = FactoryBot.create(:page, slug: "about")
      get "/about?utm_source=newsletter"
      assert_select "link[rel=canonical][href=?]", page.url
    end

    it "points a product at its clean URL" do
      product = FactoryBot.create(:product, name: "Blue Widget")
      get "/product/blue-widget?ref=x"
      assert_select "link[rel=canonical][href=?]", product.url
    end
  end
end
