# frozen_string_literal: true

module Payments
  # Creates charges to a customer's funding source (identitified by a token)
  # for the total amount of an order using the Stripe payment gateway.
  class StripePaymentIntent
    # Include the latest charge in responses, to see how the card was used.
    EXPAND = ["latest_charge"].freeze

    STRIPE_WEBHOOK = "Stripe Webhook"

    attr_reader :error, :payment

    STRIPE_MOTO = "Stripe MOTO"

    # Set +moto+ for a card an administrator enters for a customer over the
    # phone (mail order / telephone order). The card holder isn't there to
    # authenticate, so Stripe exempts it from Strong Customer Authentication.
    # MOTO must be enabled on the Stripe account.
    def initialize(order:, payment_method:, idempotency_key:, payment_intent_id: nil, payment_intent: nil, customer: nil, stored: false, moto: false)
      @order = order
      @moto = moto
      @payment_intent = payment_intent
      @payment_intent_id = payment_intent_id
      @payment_method = payment_method
      @idempotency_key = idempotency_key
      @customer = customer
      @stored = stored
    end

    # Stripe errors that leave the payment unpaid and are reported to the
    # customer rather than raised.
    PAYMENT_ERRORS = [
      ::Stripe::APIError, ::Stripe::IdempotencyError,
      ::Stripe::CardError, ::Stripe::InvalidRequestError
    ].freeze

    def attempt(service_provider: default_service_provider)
      return if @order.payment_received?

      handling_payment_errors(service_provider) do
        @payment_intent ||= find_or_create_intent
      end
    end

    # Confirms a payment intent that requires confirmation, such as after the
    # customer completes 3D Secure authentication. On failure #error is set.
    def confirm(service_provider: default_service_provider)
      handling_payment_errors(service_provider) do
        @payment_intent = ::Stripe::PaymentIntent.confirm(@payment_intent_id, {expand: EXPAND})
      end
    end

    def requires_action?
      status == "requires_action" && @payment_intent.next_action.type == "use_stripe_sdk"
    end

    def requires_confirmation?
      status == "requires_confirmation"
    end

    def succeeded?
      status == "succeeded"
    end

    def client_secret
      @payment_intent.client_secret
    end

    def status
      @payment_intent.status
    end

    def create_mobile_intent
      create_intent(confirm: false, confirmation_method: "automatic", ignore_webhook: false)
    end

    def create_webhook_payment
      create_payment(service_provider: STRIPE_WEBHOOK)
    end

    def log_failed_payment
      create_payment(service_provider: STRIPE_WEBHOOK, accepted: false)
      @error = @payment_intent.last_payment_error
      add_order_comment(service_provider: STRIPE_WEBHOOK)
    end

    def ignore_webhook?
      @payment_intent.respond_to?(:metadata) && @payment_intent.metadata["ignore_webhook"] == "true"
    end

    private

    # Runs the Stripe request in the block, then records a payment if the
    # intent succeeded. Payment errors are kept in #error and noted on the
    # order instead of being raised.
    def handling_payment_errors(service_provider)
      yield
    rescue *PAYMENT_ERRORS => exception
      @error = exception
      add_order_comment(service_provider: service_provider)
    else
      create_payment(service_provider: service_provider) if succeeded?
    end

    def find_or_create_intent
      if @payment_intent_id
        ::Stripe::PaymentIntent.retrieve({id: @payment_intent_id, expand: EXPAND})
      else
        create_intent(confirm: true, confirmation_method: "manual", ignore_webhook: true)
      end
    end

    def create_payment(service_provider:, accepted: true)
      transaction_id = @payment_intent.id

      if accepted
        return if Payment.exists?(transaction_id: transaction_id, accepted: true)
        order_id = nil
      else
        order_id = @order.id
      end

      @payment = Payment.create!(
        order_id: order_id,
        cart_id: @order.order_number,
        amount: @order.total,
        accepted: accepted,
        service_provider: service_provider,
        transaction_id: transaction_id,
        raw_auth_message: @payment_intent.to_s,
        apple_pay: apple_pay?,
        stored: apple_pay? || @stored
      )
    end

    def create_intent(confirm:, confirmation_method:, ignore_webhook:)
      @payment_intent = ::Stripe::PaymentIntent.create(
        {
          payment_method: @payment_method,
          amount: (@order.total * 100).to_i,
          currency: "gbp",
          confirmation_method: confirmation_method,
          confirm: confirm,
          description: @order.order_number,
          customer: @customer.try(:customer_id),
          # Stripe metadata values are strings -- use #to_s to be explicit
          metadata: {
            ignore_webhook: ignore_webhook.to_s
          },
          expand: EXPAND,
          **moto_options
        },
        idempotency_key: @idempotency_key
      )
    end

    def moto_options
      @moto ? {payment_method_options: {card: {moto: true}}} : {}
    end

    def default_service_provider
      @moto ? STRIPE_MOTO : "Stripe Web"
    end

    def add_order_comment(service_provider:)
      @order.order_comments << OrderComment.new(
        comment: "#{service_provider} payment failed: #{@error.message}"
      )
    end

    # Whether the card was in an Apple Pay wallet, from the intent's latest
    # charge. The charge is expanded in the intents we create, confirm and
    # retrieve; intents from webhooks only have its id, so it's fetched.
    def apple_pay?
      return @apple_pay if defined?(@apple_pay)

      charge = @payment_intent.latest_charge
      charge = ::Stripe::Charge.retrieve(charge) if charge.is_a?(String)
      @apple_pay = charge&.to_hash&.dig(:payment_method_details, :card, :wallet, :type) == "apple_pay"
    rescue ::Stripe::StripeError => e
      Rails.error.report(e, handled: true, severity: :warning, context: {payment_intent: @payment_intent.id})
      @apple_pay = false
    end
  end
end
