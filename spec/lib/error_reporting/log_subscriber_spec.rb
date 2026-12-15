require "rails_helper"

RSpec.describe ErrorReporting::LogSubscriber do
  let(:logger) { instance_double(Logger, warn: nil, error: nil) }
  let(:subscriber) { described_class.new(logger) }

  it "logs handled errors at their severity, with context" do
    subscriber.report(RuntimeError.new("boom"), handled: true, severity: :warning, context: {id: 1})
    expect(logger).to have_received(:warn).with("[warning] RuntimeError: boom {id: 1}")
  end

  it "logs handled errors as errors" do
    subscriber.report(RuntimeError.new("boom"), handled: true, severity: :error, context: {})
    expect(logger).to have_received(:error).with("[error] RuntimeError: boom")
  end

  it "leaves unhandled errors to Rails' own logging" do
    subscriber.report(RuntimeError.new("boom"), handled: false, severity: :error, context: {})
    expect(logger).not_to have_received(:error)
  end

  it "is subscribed to Rails.error" do
    expect(Rails.error.instance_variable_get(:@subscribers)).to include(an_instance_of(described_class))
  end
end
