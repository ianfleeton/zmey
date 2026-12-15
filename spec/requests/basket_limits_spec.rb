require "rails_helper"

RSpec.describe "Basket limits", type: :request do
  before { FactoryBot.create(:website) }

  let(:product) { FactoryBot.create(:product) }

  def current_basket
    Basket.order(:id).last
  end

  # Follow the redirect, as a browser would, so the "Added to basket." notice
  # is shown and doesn't carry over to the next request.
  def add_to_basket(product)
    post "/basket/add", params: {product_id: product.id}
    follow_redirect!
  end

  it "refuses a new line once the basket holds the most items" do
    add_to_basket(product)
    stub_const("Basket::MAX_ITEMS", 1)

    post "/basket/add", params: {product_id: FactoryBot.create(:product).id}

    expect(response).to redirect_to(basket_path)
    expect(flash[:notice]).to eq I18n.t("controllers.basket.item_limit_reached", max: 1)
    expect(current_basket.basket_items.count).to eq 1
  end

  it "still lets a line's quantity grow when the basket is full" do
    add_to_basket(product)
    stub_const("Basket::MAX_ITEMS", 1)

    post "/basket/add", params: {product_id: product.id}

    expect(current_basket.basket_items.sole.quantity).to eq 2
  end

  it "adds products in bulk" do
    other = FactoryBot.create(:product)
    post "/basket/add_update_multiple", params: {qty: {product.id.to_s => "2", other.id.to_s => "3"}}
    expect(current_basket.basket_items.pluck(:product_id, :quantity))
      .to contain_exactly([product.id, 2], [other.id, 3])
  end

  it "refuses new lines added in bulk once the basket is full" do
    add_to_basket(product)
    stub_const("Basket::MAX_ITEMS", 1)

    post "/basket/add_update_multiple",
      params: {qty: {FactoryBot.create(:product).id.to_s => "1"}},
      headers: {"X-Requested-With" => "XMLHttpRequest"}

    expect(response).to have_http_status(:unprocessable_entity)
    expect(response.parsed_body["error"]).to include "up to 1 different items"
  end

  it "refuses more than the most of one item" do
    post "/basket/add", params: {product_id: product.id, quantity: BasketItem::MAX_QUANTITY + 1}

    expect(flash[:notice]).to eq I18n.t("controllers.basket.too_many_of_item", max: BasketItem::MAX_QUANTITY)
    expect(BasketItem.count).to eq 0
  end
end
