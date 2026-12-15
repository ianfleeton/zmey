require "rails_helper"

RSpec.describe DiscountUse, type: :model do
  let(:order) { FactoryBot.create(:order) }

  def use_of(discount)
    DiscountUse.create!(discount: discount, order: order)
  end

  describe "#record!" do
    it "takes one from the discount's remaining uses" do
      discount = FactoryBot.create(:discount, uses_remaining: 3)
      expect(use_of(discount).record!).to be true
      expect(discount.reload.uses_remaining).to eq 2
    end

    it "only counts each use once" do
      discount = FactoryBot.create(:discount, uses_remaining: 3)
      use = use_of(discount)
      use.record!
      expect(use.record!).to be false
      expect(DiscountUse.find(use.id).record!).to be false
      expect(discount.reload.uses_remaining).to eq 2
    end

    it "counts uses of the same discount by different orders" do
      discount = FactoryBot.create(:discount, uses_remaining: 3)
      stale = Discount.find(discount.id)
      use_of(discount).record!
      DiscountUse.create!(discount: stale, order: FactoryBot.create(:order)).record!
      expect(discount.reload.uses_remaining).to eq 1
    end

    it "leaves unlimited discounts unlimited" do
      discount = FactoryBot.create(:discount, uses_remaining: nil)
      use_of(discount).record!
      expect(discount.reload.uses_remaining).to be_nil
    end

    it "does not go below zero" do
      discount = FactoryBot.create(:discount, uses_remaining: 0)
      use_of(discount).record!
      expect(discount.reload.uses_remaining).to eq 0
    end
  end
end
