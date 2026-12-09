Resend.api_key = ENV["RESEND_API_KEY"]
HTTParty::Basement.default_timeout 15

class ResendDelivery < Resend::Mailer
  TRANSPORT_ERRORS = [Timeout::Error, SocketError, SystemCallError, OpenSSL::SSL::SSLError, HTTParty::Error].freeze

  def deliver!(mail)
    super
  rescue *TRANSPORT_ERRORS => e
    raise Resend::Error, "#{e.class}: #{e.message}"
  end
end

ActiveSupport.on_load(:action_mailer) { add_delivery_method :resend, ResendDelivery }
