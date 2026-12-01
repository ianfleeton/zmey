require "rails_helper"

RSpec.describe "Not found paths admin", type: :request do
  before do
    FactoryBot.create(:website)
    sign_in FactoryBot.create(:administrator)
  end

  describe "GET /admin/not_found_paths" do
    it "lists paths with a link to add a redirect" do
      2.times { NotFoundPath.record(path: "/old/page") }
      get admin_not_found_paths_path
      assert_select ".not-found-path", text: "/old/page"
      assert_select "a[href=?]", admin_slug_histories_path(slug: "old/page")
    end

    it "says when nothing has been recorded" do
      get admin_not_found_paths_path
      expect(response.body).to include I18n.t("admin.not_found_paths.index.none")
    end
  end

  it "pre-fills the redirect form with the slug" do
    get admin_slug_histories_path(slug: "old/page")
    assert_select "input[name='slug_history[slug]'][value='old/page']"
  end

  it "stops listing a path once a redirect is added for it" do
    NotFoundPath.record(path: "/old/page")
    page = FactoryBot.create(:page)
    post admin_slug_histories_path, params: {slug_history: {slug: "old/page", page_id: page.id}}
    expect(NotFoundPath.count).to eq 0
  end

  it "dismisses a path" do
    NotFoundPath.record(path: "/old")
    delete admin_not_found_path_path(NotFoundPath.sole)
    expect(NotFoundPath.count).to eq 0
  end

  it "clears all paths" do
    NotFoundPath.record(path: "/a")
    NotFoundPath.record(path: "/b")
    delete destroy_all_admin_not_found_paths_path
    expect(NotFoundPath.count).to eq 0
  end
end
