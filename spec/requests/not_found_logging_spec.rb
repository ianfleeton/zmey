require "rails_helper"

RSpec.describe "Logging 404s", type: :request do
  before { FactoryBot.create(:website) }

  it "records a storefront 404 without the query string" do
    get "/missing?utm_source=x", headers: {"HTTP_REFERER" => "https://example.org/links"}
    expect(response).to have_http_status(:not_found)
    expect(NotFoundPath.sole).to have_attributes(
      path: "/missing", hit_count: 1, last_referer: "https://example.org/links"
    )
  end

  it "does not record a POST" do
    post "/missing"
    expect(NotFoundPath.count).to eq 0
  end

  it "does not record admin 404s" do
    sign_in FactoryBot.create(:administrator)
    get "/admin/pages/999999/edit"
    expect(NotFoundPath.count).to eq 0
  end

  it "does not record a path that redirects through slug history" do
    page = FactoryBot.create(:page, slug: "old")
    page.update!(slug: "new")
    get "/old"
    expect(NotFoundPath.count).to eq 0
  end

  context "when rendered by the exceptions app" do
    around do |example|
      env_config = Rails.application.env_config
      original = env_config.slice("action_dispatch.show_exceptions", "action_dispatch.show_detailed_exceptions")
      env_config["action_dispatch.show_exceptions"] = :all
      env_config["action_dispatch.show_detailed_exceptions"] = false
      example.run
    ensure
      env_config.merge!(original)
    end

    it "records the original path" do
      get "/a~b"
      expect(NotFoundPath.pluck(:path)).to eq ["/a~b"]
    end

    it "does not record a POST the router can't match" do
      post "/a~b"
      expect(NotFoundPath.count).to eq 0
    end
  end
end
