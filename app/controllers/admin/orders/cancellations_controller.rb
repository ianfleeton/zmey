module Admin
  module Orders
    class CancellationsController < AdminController
      before_action :set_order

      def new
        @cancellation = OrderCancellation.new(order: @order)
      end

      def create
        @cancellation = OrderCancellation.new(
          cancellation_params.merge(order: @order, administrator: current_administrator, website: website)
        )
        if @cancellation.save
          redirect_to edit_admin_order_path(@order), notice: t(".cancelled")
        else
          render :new, status: :unprocessable_entity
        end
      end

      private

      def set_order
        @order = Order.find(params[:order_id])
      end

      def cancellation_params
        params.fetch(:order_cancellation, {}).permit(:refund_method, :notify_customer)
      end
    end
  end
end
