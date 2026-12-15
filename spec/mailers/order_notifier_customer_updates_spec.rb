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

RSpec.describe OrderNotifier, "#cancellation" do
  it "tells the customer the order was cancelled and refunded" do
    website = FactoryBot.create(:website)
    order = FactoryBot.create(:order)
    Payment.create!(order: order, amount: -15, accepted: true, service_provider: "Cheque")
    mail = OrderNotifier.cancellation(website, order)
    expect(mail.subject).to include "#{order.order_number} cancelled"
    expect(mail.body.encoded).to include "refunded 15.00 GBP"
  end
end
