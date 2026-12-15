require "rails_helper"

RSpec.describe Orders::PaymentPolicy do
  def policy(outstanding:, paid:, canceled: false)
    order = instance_double(Order, outstanding_payment_amount: outstanding, amount_paid: paid, canceled?: canceled)
    Orders::PaymentPolicy.new(order)
  end

  it "allows up to the outstanding amount, and refunds up to the amount paid" do
    p = policy(outstanding: 30, paid: 20)
    expect([p.max_payment, p.min_payment]).to eq [30, -20]
  end

  it "allows no payment when the order is overpaid" do
    expect(policy(outstanding: -5, paid: 55).max_payment).to eq 0
  end

  it "allows only refunds on a cancelled order" do
    expect(policy(outstanding: 30, paid: 0, canceled: true).max_payment).to eq 0
  end

  it "adds an error and returns false for a disallowed amount" do
    payment = Payment.new(amount: 31)
    expect(policy(outstanding: 30, paid: 0).check(payment)).to be false
    expect(payment.errors[:amount]).to be_present
  end
end
