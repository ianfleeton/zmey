class DiscountUse < ApplicationRecord
  # Associations
  belongs_to :discount
  belongs_to :order

  # Counts this use against the discount's remaining uses, once only, even if
  # the order is finalised again or by two processes at the same time.
  #
  # Returns true if this call recorded the use.
  def record!
    transaction do
      claimed = DiscountUse.where(id: id, recorded_at: nil)
        .update_all(recorded_at: Time.current) == 1
      if claimed
        Discount.where(id: discount_id).where("uses_remaining > 0")
          .update_all("uses_remaining = uses_remaining - 1")
      end
      claimed
    end
  end
end
