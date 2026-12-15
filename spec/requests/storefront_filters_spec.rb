require "rails_helper"

RSpec.describe "Storefront filters outside the storefront", type: :request do
  let!(:website) { FactoryBot.create(:website) }

  it "creates a basket for storefront pages" do
    expect { get "/basket" }.to change(Basket, :count).by(1)
  end

  it "doesn't create a basket for admin pages" do
    sign_in FactoryBot.create(:administrator)
    expect { get admin_pages_path }.not_to change(Basket, :count)
    expect(response).to have_http_status(:ok)
  end

  it "doesn't create a basket for API requests" do
    key = FactoryBot.create(:api_key)
    expect {
      get api_admin_pages_path, headers: {
        "HTTP_AUTHORIZATION" => ActionController::HttpAuthentication::Basic.encode_credentials(key.key, "")
      }
    }.not_to change(Basket, :count)
    expect(response).to have_http_status(:ok)
  end

  it "lets administrators into the admin area of a private website" do
    website.update!(private: true)
    sign_in FactoryBot.create(:administrator)
    get admin_pages_path
    expect(response).to have_http_status(:ok)
  end

  it "still asks customers to sign in on a private website" do
    website.update!(private: true)
    get "/basket"
    expect(response).to redirect_to(sign_in_path)
  end
end
