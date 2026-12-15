require "rails_helper"

RSpec.describe OrderNotifier, "#payment_refund" do
  it "tells the customer how much was refunded" do
    website = FactoryBot.create(:website)
    order = FactoryBot.create(:order, email_address: "buyer@example.org")
    payment = Payment.new(amount: -12.5)
    mail = OrderNotifier.payment_refund(website, order, payment)
    expect(mail.to).to eq ["buyer@example.org"]
    expect(mail.subject).to include order.order_number
    expect(mail.body.encoded).to include "12.50 GBP"
  end
end
