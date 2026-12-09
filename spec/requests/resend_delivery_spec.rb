require "rails_helper"

RSpec.describe "Password reset email delivery through Resend", type: :request do
  include WebMock::API

  around do |example|
    original_method = ActionMailer::Base.delivery_method
    original_key = Resend.api_key
    ActionMailer::Base.delivery_method = :resend
    Resend.api_key = "re_test"
    VCR.turned_off { example.run }
  ensure
    ActionMailer::Base.delivery_method = original_method
    Resend.api_key = original_key
  end

  it "posts the reset email to the Resend API" do
    body = nil
    stub_request(:post, "https://api.resend.com/emails")
      .with(headers: { "Authorization" => "Bearer re_test" }) { |req| body = JSON.parse(req.body) }
      .to_return(status: 200, body: { id: "email_123" }.to_json, headers: { "Content-Type" => "application/json" })
    user = create(:user)

    post user_password_path, params: { user: { email: user.email } }

    expect(body["to"]).to eq([user.email])
    expect(body["from"]).to eq(Devise.mailer_sender)
    expect(body["html"]).to include("reset_password_token=")
  end

  it "shows an alert when Resend rejects the email" do
    stub_request(:post, "https://api.resend.com/emails")
      .to_return(status: 403, body: { statusCode: 403, name: "validation_error", message: "The domain is not verified" }.to_json,
                 headers: { "Content-Type" => "application/json" })
    user = create(:user)

    post user_password_path, params: { user: { email: user.email } }, headers: { "HTTP_REFERER" => new_user_password_url }

    expect(response).to redirect_to(new_user_password_url)
    follow_redirect!
    expect(response.body).to include("We couldn&#39;t send that email.")
  end

  it "shows an alert when Resend times out" do
    stub_request(:post, "https://api.resend.com/emails").to_timeout
    admin = create(:admin_user)

    post admin_user_password_path, params: { admin_user: { email: admin.email } },
                                   headers: { "HTTP_REFERER" => new_admin_user_password_url }

    expect(response).to redirect_to(new_admin_user_password_url)
  end
end
