require "rails_helper"

RSpec.describe "Admin payments", type: :request do
  include ActiveJob::TestHelper

  let!(:website) { FactoryBot.create(:website) }
  let(:administrator) { FactoryBot.create(:administrator) }
  let(:order) do
    FactoryBot.create(:order, :unpaid, shipping_amount: 0).tap do |order|
      FactoryBot.create(:order_line, order: order, product_price: 50, quantity: 1)
      order.save!
    end
  end

  before { sign_in administrator }

  def pay(amount, **extra)
    post admin_payments_path, params: {
      payment: {service_provider: "Cheque", amount: amount, order_id: order.id}, **extra
    }
  end

  it "records a payment taken by the signed in administrator" do
    expect(order.total).to eq 50
    pay("50")
    expect(response).to redirect_to edit_admin_order_path(order)
    expect(Payment.sole).to have_attributes(amount: 50, accepted: true, administrator: administrator)
  end

  it "refuses more than is outstanding" do
    pay("50.01")
    expect(response).to have_http_status(:unprocessable_entity)
    expect(response.body).to include "the 50.0 outstanding"
    expect(Payment.count).to eq 0
  end

  it "refuses a zero payment" do
    pay("0")
    expect(Payment.count).to eq 0
  end

  context "when the order has been paid" do
    before { pay("50") }

    it "allows a refund up to the amount paid" do
      pay("-20")
      expect(order.reload.amount_paid).to eq 30
    end

    it "refuses a refund of more than was paid" do
      pay("-50.01")
      expect(response.body).to include "refund more than the 50.0 paid"
      expect(Payment.count).to eq 1
    end

    it "emails the customer about a refund when asked" do
      expect { pay("-20", send_refund_email: "1") }
        .to have_enqueued_mail(OrderNotifier, :payment_refund)
    end

    it "doesn't email about a refund otherwise" do
      expect { pay("-20") }.not_to have_enqueued_mail(OrderNotifier, :payment_refund)
    end
  end

  it "shows who took each payment on the order" do
    pay("50")
    get edit_admin_order_path(order)
    expect(response.body).to include administrator.email
  end
end
