require "rails_helper"

# Exercises config.exceptions_app as production does, with detailed
# exception pages turned off.
RSpec.describe "Error pages", type: :request do
  let!(:website) { FactoryBot.create(:website, name: "Widget World") }

  around do |example|
    env_config = Rails.application.env_config
    original = env_config.slice("action_dispatch.show_exceptions", "action_dispatch.show_detailed_exceptions")
    env_config["action_dispatch.show_exceptions"] = :all
    env_config["action_dispatch.show_detailed_exceptions"] = false
    example.run
  ensure
    env_config.merge!(original)
  end

  it "renders the site's 404 page for a path the router can't match" do
    get "/a~b"
    expect(response).to have_http_status(:not_found)
    expect(response.body).to include("Widget World", "Page Not Found")
  end

  it "renders the site's 404 page for a POST to an unknown path" do
    post "/nowhere"
    expect(response).to have_http_status(:not_found)
    expect(response.body).to include "Page Not Found"
  end

  it "renders a branded 500 page" do
    allow_any_instance_of(PagesController).to receive(:show).and_raise("boom")
    get "/"
    expect(response).to have_http_status(:internal_server_error)
    expect(response.body).to include("Widget World", I18n.t("error_pages.title_500"))
  end

  it "falls back to the static 500 page if the branded one fails" do
    allow_any_instance_of(PagesController).to receive(:show).and_raise("boom")
    allow(Website).to receive(:first).and_raise("database down")
    get "/"
    expect(response).to have_http_status(:internal_server_error)
    expect(response.body).to include "We’re sorry, but something went wrong"
  end

  it "returns just the status for non-HTML requests" do
    allow_any_instance_of(PagesController).to receive(:show).and_raise("boom")
    get "/", headers: {"Accept" => "application/json"}
    expect(response).to have_http_status(:internal_server_error)
    expect(response.body).to be_empty
  end
end
