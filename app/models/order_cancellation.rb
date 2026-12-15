# Cancels an order on behalf of an administrator:
#
# * Refunds everything paid, as a negative payment by +refund_method+.
# * Sets the status to CANCELED and locks the order.
# * Adds an order comment naming the administrator.
# * Optionally emails the customer.
#
# Orders that have shipped or been processed can't be cancelled.
class OrderCancellation
  include ActiveModel::Model
  include ActiveModel::Attributes

  attribute :notify_customer, :boolean, default: true
  attr_accessor :order, :administrator, :refund_method, :website

  validates_presence_of :order, :administrator
  validates_presence_of :refund_method, if: :refundable?
  validate :cancellable

  def refund_amount
    [order&.amount_paid.to_d, 0].max
  end

  def refundable?
    refund_amount.positive?
  end

  # Returns false, with errors, if the cancellation isn't valid.
  def save
    return false unless valid?

    Order.transaction do
      add_refund if refundable?
      order.reload
      order.status = Enums::PaymentStatus::CANCELED
      order.locked = true
      order.save!
      order.order_comments.create!(comment: "Order cancelled by #{administrator.email}")
    end
    OrderNotifier.cancellation(website, order).deliver_later if notify_customer
    true
  end

  private

  def add_refund
    Payment.create!(
      order: order, amount: -refund_amount, accepted: true,
      service_provider: refund_method, administrator: administrator
    )
  end

  def cancellable
    return unless order

    if order.canceled?
      errors.add(:base, :already_cancelled)
    elsif order.processed_at? || order.shipments.where.not(shipped_at: nil).exists?
      errors.add(:base, :already_processed)
    end
  end
end
