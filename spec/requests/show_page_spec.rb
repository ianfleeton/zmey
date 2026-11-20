require "rails_helper"

RSpec.describe "Showing pages", type: :request do
  before { FactoryBot.create(:website) }

  let!(:page) { FactoryBot.create(:page, slug: "current", title: "Current page") }

  it "shows a visible page" do
    get "/current"
    expect(response).to have_http_status(:ok)
    expect(response.body).to include "Current page"
  end

  it "permanently redirects an old slug to the page's current URL" do
    page.update!(slug: "renamed")
    get "/current"
    expect(response).to redirect_to("/renamed")
    expect(response).to have_http_status(:moved_permanently)
  end

  it "permanently redirects a shortcut to its target" do
    FactoryBot.create(:page, slug: "shortcut", canonical_page: page)
    get "/shortcut"
    expect(response).to redirect_to("/current")
    expect(response).to have_http_status(:moved_permanently)
  end

  it "returns 404 for an unknown slug" do
    get "/nowhere"
    expect(response).to have_http_status(:not_found)
  end

  context "with a hidden page" do
    before { page.update!(visible: false) }

    it "returns 404 to customers" do
      get "/current"
      expect(response).to have_http_status(:not_found)
      expect(response.body).not_to include "Current page"
    end

    it "shows the page to administrators, marked noindex" do
      sign_in FactoryBot.create(:administrator)
      get "/current"
      expect(response).to have_http_status(:ok)
      expect(response.body).to include "Current page"
      expect(response.body).to match(/<meta[^>]+noindex/)
    end
  end
end
