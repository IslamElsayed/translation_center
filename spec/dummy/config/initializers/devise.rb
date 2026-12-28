Devise.setup do |config|
  require "devise/orm/active_record"
  config.mailer_sender = "translation-center@example.com"
  config.navigational_formats = ["*/*", :html, :js]
  config.sign_out_via = :delete
end
