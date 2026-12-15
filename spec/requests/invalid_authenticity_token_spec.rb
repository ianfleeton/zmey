require "rails_helper"

RSpec.describe "Expired form tokens", type: :request do
  before { FactoryBot.create(:website) }

  around do |example|
    ActionController::Base.allow_forgery_protection = true
    example.run
  ensure
    ActionController::Base.allow_forgery_protection = false
  end

  it "sends the customer back to the form with a message" do
    post "/basket/add", params: {product_id: 1, authenticity_token: "stale"},
      headers: {"HTTP_REFERER" => "http://www.example.com/product/widget"}
    expect(response).to redirect_to("http://www.example.com/product/widget")
    expect(flash[:notice]).to eq I18n.t("controllers.application.invalid_authenticity_token")
  end

  it "goes to the home page without a referrer" do
    post "/basket/add", params: {product_id: 1, authenticity_token: "stale"}
    expect(response).to redirect_to(root_path)
  end

  it "returns a JSON error for scripts" do
    post "/basket/add_update_multiple", params: {authenticity_token: "stale"},
      headers: {"X-Requested-With" => "XMLHttpRequest", "Accept" => "application/json"}
    expect(response).to have_http_status(:unprocessable_entity)
    expect(response.parsed_body["error"]).to include "expired"
  end
end
