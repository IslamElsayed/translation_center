ENV["RAILS_ENV"] ||= "test"

require_relative "dummy/config/environment"
require "rspec/rails"
require "factory_bot_rails"

ActiveRecord::Migrator.migrations_paths = [File.expand_path("dummy/db/migrate", __dir__)]
ActiveRecord::Migration.maintain_test_schema!

# factory_bot_rails looks under Rails.root, which is the dummy app
FactoryBot.definition_file_paths = [File.expand_path("factories", __dir__)]
FactoryBot.reload

Dir[File.expand_path("support/**/*.rb", __dir__)].each { |file| require file }

RSpec.configure do |config|
  config.use_transactional_fixtures = true
  config.infer_spec_type_from_file_location!
  config.filter_rails_from_backtrace!
  config.include FactoryBot::Syntax::Methods
  config.include Devise::Test::IntegrationHelpers, type: :request
  config.order = :random
  Kernel.srand config.seed
end
