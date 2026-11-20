require "rails_helper"

RSpec.describe "Products", type: :request do
  before { FactoryBot.create(:website) }

  let!(:product) { FactoryBot.create(:product, name: "Blue Widget") }

  describe "GET /product/:slug" do
    it "shows the product with that slug" do
      FactoryBot.create(:product, name: "Red Gadget")
      get "/product/blue-widget"
      expect(response).to have_http_status(:ok)
      expect(response.body).to include "Blue Widget"
      expect(response.body).not_to include "Red Gadget"
    end

    it "returns 404 for an unknown slug" do
      get "/product/nothing-here"
      expect(response).to have_http_status(:not_found)
    end

    context "when the product is inactive" do
      before { product.update!(active: false) }

      it "returns 404 to customers" do
        get product.path
        expect(response).to have_http_status(:not_found)
      end

      it "shows the product to administrators, marked noindex" do
        sign_in FactoryBot.create(:administrator)
        get product.path
        expect(response).to have_http_status(:ok)
        expect(response.body).to match(/<meta[^>]+noindex/)
      end
    end
  end

  describe "GET /products/:id (old URLs)" do
    it "permanently redirects to the slug URL" do
      get "/products/#{product.id}-blue-widget"
      expect(response).to redirect_to("/product/blue-widget")
      expect(response).to have_http_status(:moved_permanently)
    end

    it "redirects even when the name part is out of date" do
      get "/products/#{product.id}-old-name"
      expect(response).to redirect_to("/product/blue-widget")
    end

    it "returns 404 for an unknown product" do
      get "/products/999999-missing"
      expect(response).to have_http_status(:not_found)
    end
  end
end
