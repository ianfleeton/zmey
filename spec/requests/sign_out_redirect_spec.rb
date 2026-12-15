require "rails_helper"

RSpec.describe "Signing out", type: :request do
  before { FactoryBot.create(:website) }

  # customer_sessions_path names the sign out route.
  def sign_out(redirect_to)
    post customer_sessions_path, params: {redirect_to: redirect_to}
  end

  it "redirects to a page on this site" do
    sign_out("/basket")
    expect(response).to redirect_to("/basket")
  end

  it "ignores another site and goes to sign in" do
    sign_out("https://evil.example/phish")
    expect(response).to redirect_to(new_customer_session_path)
  end

  it "ignores protocol-relative URLs" do
    sign_out("//evil.example/phish")
    expect(response).to redirect_to(new_customer_session_path)
  end
end
