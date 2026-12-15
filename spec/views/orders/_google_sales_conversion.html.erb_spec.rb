# frozen_string_literal: true

require "rails_helper"

RSpec.describe "orders/_google_sales_conversion.html.erb", type: :view do
  let(:order) { FactoryBot.create(:order) }

  before do
    FactoryBot.create(:order_line, order: order)
    without_partial_double_verification do
      allow(view).to receive(:website).and_return(FactoryBot.build(:website))
    end
  end

  it "passes the purchase to gtag as JSON" do
    render partial: "google_sales_conversion", locals: {order: order}
    json = rendered[/gtag\('event', 'purchase', (.*)\);/, 1]
    expect(JSON.parse(json)).to include("transaction_id" => order.order_number)
  end

  it "escapes product names so they can't end the script" do
    FactoryBot.create(:order_line, order: order, product_name: "</script><script>alert(1)</script>")
    render partial: "google_sales_conversion", locals: {order: order}
    expect(rendered.scan("</script>").size).to eq 1
    expect(rendered).to include '\\u003c/script\\u003e'
  end
end
