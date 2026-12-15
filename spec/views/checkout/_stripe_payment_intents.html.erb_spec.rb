require "rails_helper"

RSpec.describe "checkout/_stripe_payment_intents.html.erb", type: :view do
  let(:card) do
    Payments::StripePaymentMethod.new(
      double(id: "pm_saved", card: double(brand: "visa", last4: "4242", exp_month: 12, exp_year: 2030))
    )
  end

  before do
    assign(:order, FactoryBot.build(:order))
    without_partial_double_verification do
      allow(view).to receive_messages(
        logged_in?: true, current_user: FactoryBot.build(:user)
      )
    end
    allow(Rails.application.credentials).to receive(:stripe_publishable_key).and_return("pk_test_configured")
    allow_any_instance_of(Payments::StripeCustomer).to receive(:payment_methods).and_return([card])
  end

  it "posts saved cards to the payment intents endpoint" do
    render
    assert_select "form.saved-form[action=?]", payments_stripe_payment_intents_path do
      assert_select "input[name=payment_method_id][value=pm_saved]"
      assert_select "button", text: "Pay with visa ending in 4242 expires 12/2030"
    end
  end

  it "uses the configured publishable key" do
    render
    expect(rendered).to include 'Stripe("pk_test_configured")'
    expect(rendered).not_to match(/pk_(live|test)_(?!configured)/)
  end
end
