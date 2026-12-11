class ApplicationMailer < ActionMailer::Base
  default from: -> { ENV["SMTP_USERNAME"].presence || Rails.configuration.x.contact_email }
  layout "mailer"
end
