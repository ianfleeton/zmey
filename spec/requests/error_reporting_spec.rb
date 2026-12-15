require "rails_helper"

RSpec.describe "Reporting handled errors", type: :request do
  let(:reported) { [] }
  let(:collector) do
    errors = reported
    Class.new { define_method(:report) { |error, **options| errors << [error, options] } }.new
  end

  around do |example|
    Rails.error.subscribe(collector)
    example.run
  ensure
    Rails.error.unsubscribe(collector)
  end

  before { FactoryBot.create(:website) }

  it "reports a failure to log a 404 and still shows the page" do
    allow(NotFoundPath).to receive(:record).and_raise(ActiveRecord::StatementInvalid, "locked")
    get "/missing"
    expect(response).to have_http_status(:not_found)
    error, options = reported.sole
    expect(error).to be_a(ActiveRecord::StatementInvalid)
    expect(options).to include(handled: true, context: hash_including(path: "/missing"))
  end
end
