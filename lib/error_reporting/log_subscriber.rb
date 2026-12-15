# frozen_string_literal: true

module ErrorReporting
  # Writes errors reported through Rails.error to the log, so handled errors
  # are recorded even when no error tracking service is set up.
  #
  # Unhandled errors are left alone because Rails already logs them.
  class LogSubscriber
    def initialize(logger = Rails.logger)
      @logger = logger
    end

    def report(error, handled:, severity:, context:, source: nil)
      return unless handled

      message = "[#{severity}] #{error.class}: #{error.message}"
      message += " #{context.inspect}" if context.present?
      (severity == :error) ? @logger.error(message) : @logger.warn(message)
    end
  end
end
