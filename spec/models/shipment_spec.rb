require "rails_helper"

RSpec.describe Shipment, type: :model do
  describe "tracking_url" do
    it "allows web addresses" do
      expect(FactoryBot.build(:shipment, tracking_url: "https://track.example/123")).to be_valid
    end

    it "rejects other schemes" do
      expect(FactoryBot.build(:shipment, tracking_url: "javascript:alert(1)")).not_to be_valid
    end
  end

  it { should belong_to(:order) }
  it { should validate_presence_of(:order_id) }
end
