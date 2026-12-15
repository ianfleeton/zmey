# frozen_string_literal: true

module Orders
  class Recycler
    # Unpaid orders older than this are left alone, so an old order an
    # administrator may be following up doesn't change under them.
    MAX_AGE = 21.days

    # Returns a new order or recycles a previous order specified by +id+ if that
    # order is eligible for recycling: it's waiting for payment, recent, and
    # nothing has ever been paid against it.
    #
    # A recycled order loses its lines and discount uses, which are rebuilt
    # from the basket.
    def self.new_or_recycled(id)
      order = Order.find_by(id: id, paid_on: nil, created_at: MAX_AGE.ago..)
      if order&.waiting_for_payment? && !order.payments.where(accepted: true).exists?
        order.order_lines.delete_all
        order.discount_uses.delete_all
        order
      else
        Order.new
      end
    end
  end
end
