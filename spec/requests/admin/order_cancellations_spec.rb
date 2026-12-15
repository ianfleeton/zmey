require "rails_helper"

RSpec.describe "Admin order cancellation", type: :request do
  include ActiveJob::TestHelper

  let!(:website) { FactoryBot.create(:website) }
  let(:administrator) { FactoryBot.create(:administrator) }
  let(:order) do
    FactoryBot.create(:order, :unpaid, shipping_amount: 0).tap do |order|
      FactoryBot.create(:order_line, order: order, product_price: 40, quantity: 1)
      order.save!
    end
  end

  before do
    sign_in administrator
    FactoryBot.create(:offline_payment_method, name: "Bank transfer")
  end

  def cancel(**params)
    post admin_order_cancellation_path(order), params: {order_cancellation: params}
  end

  it "links to cancellation from the order" do
    get edit_admin_order_path(order)
    assert_select "a[href=?]", new_admin_order_cancellation_path(order)
  end

  it "cancels an unpaid order and emails the customer" do
    expect { cancel(notify_customer: "1") }
      .to have_enqueued_mail(OrderNotifier, :cancellation)
    order.reload
    expect(order).to be_canceled
    expect(order).to be_locked
    expect(order.order_comments.last.comment).to include administrator.email
    expect(order.payments).to be_empty
  end

  it "doesn't email the customer when asked not to" do
    expect { cancel(notify_customer: "0") }.not_to have_enqueued_mail(OrderNotifier, :cancellation)
  end

  context "when the order has been paid" do
    before do
      Payment.create!(order: order, amount: 40, accepted: true, service_provider: "Cheque")
    end

    it "asks how to refund" do
      get new_admin_order_cancellation_path(order)
      expect(response.body).to include "40.00 GBP has been paid"
      cancel
      expect(response).to have_http_status(:unprocessable_entity)
      expect(order.reload).not_to be_canceled
    end

    it "refunds everything paid" do
      cancel(refund_method: "Bank transfer")
      order.reload
      expect(order).to be_canceled
      expect(order.amount_paid).to eq 0
      expect(order.payments.order(:id).last).to have_attributes(
        amount: -40, service_provider: "Bank transfer", administrator: administrator
      )
    end

    it "then refuses further payments" do
      cancel(refund_method: "Bank transfer")
      post admin_payments_path, params: {payment: {service_provider: "Cheque", amount: "40", order_id: order.id}}
      expect(response).to have_http_status(:unprocessable_entity)
      expect(order.reload).to be_canceled
    end
  end

  it "won't cancel a processed order" do
    order.update!(processed_at: Time.current)
    cancel
    expect(response.body).to include "can&#39;t be cancelled"
    expect(order.reload).not_to be_canceled
  end

  it "won't cancel twice" do
    cancel
    cancel
    expect(response.body).to include "already been cancelled"
  end
end
