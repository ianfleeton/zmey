# frozen_string_literal: true

module Orders
  # The payments an administrator may record against an order: no more than
  # is outstanding, and no bigger a refund than has been paid.
  class PaymentPolicy
    attr_reader :order

    def initialize(order)
      @order = order
    end

    # Cancelled orders can only be refunded.
    def max_payment
      return 0 if order.canceled?

      [order.outstanding_payment_amount, 0].max
    end

    # A refund is a negative payment, so this is zero or less.
    def min_payment
      -[order.amount_paid, 0].max.round(2)
    end

    # Adds errors to +payment+ if its amount breaks the policy. Returns true
    # if it's allowed.
    def check(payment)
      amount = payment.amount
      return true if amount.nil? # Payment validates presence.

      if amount.zero?
        payment.errors.add(:amount, :zero)
      elsif amount > max_payment
        payment.errors.add(:amount, :more_than_outstanding, max: max_payment)
      elsif amount < min_payment
        payment.errors.add(:amount, :refund_more_than_paid, max: -min_payment)
      end
      payment.errors.empty?
    end
  end
end
