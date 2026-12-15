class Admin::PaymentsController < Admin::AdminController
  def new
    order = Order.find(params[:order_id])
    @payment = Payment.new(order: order, amount: Orders::PaymentPolicy.new(order).max_payment)
  end

  # Records a payment, or a refund as a negative amount, taken by the signed
  # in administrator. Amounts are limited by Orders::PaymentPolicy.
  def create
    @payment = Payment.new(
      payment_params.merge(accepted: true, administrator: current_administrator)
    )
    order = Order.find(@payment.order_id)

    # Run the model's validations first: #valid? clears any earlier errors.
    @payment.valid?
    Orders::PaymentPolicy.new(order).check(@payment)

    if @payment.errors.empty? && @payment.save(validate: false)
      send_refund_email if @payment.amount.negative? && params[:send_refund_email] == "1"
      redirect_to edit_admin_order_path(order)
    else
      render "new", status: :unprocessable_entity
    end
  end

  private

  def send_refund_email
    OrderNotifier.payment_refund(website, @payment.order, @payment).deliver_later
  end

  def payment_params
    params.require(:payment).permit(:amount, :order_id, :raw_auth_message, :service_provider)
  end
end
