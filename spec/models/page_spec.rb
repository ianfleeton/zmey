require "rails_helper"
require_relative "shared_examples/extra_attributes_shared"

RSpec.describe Page, type: :model do
  it { should validate_length_of(:description).is_at_most(200) }

  context "uniqueness" do
    before { FactoryBot.create(:page) }
    it { should validate_uniqueness_of(:slug).case_insensitive }
    it { should validate_uniqueness_of(:title).case_insensitive }
  end

  it "allows a dot in the slug" do
    page = FactoryBot.build(:page)
    page.slug = "legacy.html"
    expect(page).to be_valid
  end

  it "allows underscores in the slug" do
    page = FactoryBot.build(:page)
    page.slug = "legacy_page"
    expect(page).to be_valid
  end

  it "nilifies blanks for extra" do
    page = FactoryBot.build(:page, extra: "")
    page.save
    expect(page.extra).to be_nil
  end

  it "prevents parent referencing self" do
    page = FactoryBot.create(:page)
    page.parent_id = page.id
    page.save
    expect(page.errors[:parent_id]).to include "cannot be self"
  end

  it "prevents parent from referencing a child" do
    page = FactoryBot.create(:page)
    child = FactoryBot.create(:page)
    page.children << child
    page.parent_id = child.id
    page.save
    expect(page.errors[:parent_id]).to include "cannot be a child"
  end

  describe "changing the slug" do
    it "records the old slug in slug history" do
      page = FactoryBot.create(:page, slug: "old")
      page.update!(slug: "new")
      expect(SlugHistory.pluck(:slug, :page_id)).to eq [["old", page.id]]
    end

    it "does not record history when the slug is unchanged" do
      page = FactoryBot.create(:page)
      page.update!(title: "Something else")
      expect(SlugHistory.count).to eq 0
    end
  end

  describe "#url" do
    it "returns a full URL using the first website setting URL" do
      FactoryBot.create(:website)
      page = FactoryBot.build(:page, slug: "slug")
      expect(page.url).to include("slug")
    end
  end

  it_behaves_like "an object with extra attributes"
end
