# Errors reach Rails.error in two ways:
#
# * Rails reports exceptions that escape a controller action or job.
# * The app reports errors it rescues and carries on from with
#   Rails.error.report(error, handled: true), so they aren't lost in the log.
#
# To send them to an error tracking service, add its gem: AppSignal, Sentry,
# Honeybadger and others subscribe to Rails.error themselves. Or subscribe
# your own object with a #report method here:
#
#   Rails.error.subscribe(MyErrorReporter.new)
Rails.application.config.after_initialize do
  Rails.error.subscribe(ErrorReporting::LogSubscriber.new)
end
