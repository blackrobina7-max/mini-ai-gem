ENV["RAILS_ENV"] ||= "test"

require_relative "spec_helper"
require_relative "dummy/config/environment"
require "rspec/rails"

# ActiveRecord::Migrator.migrations_paths defaults to the relative string
# "db/migrate", resolved against the process's cwd rather than Rails.root -
# harmless for a normal app, but wrong here since specs may run from the
# engine root (which also happens to have its own db/migrate). Point it at
# both paths explicitly, same as Rails' own plugin generator does for the
# dummy app's test_helper.
ActiveRecord::Migrator.migrations_paths = [ File.expand_path("dummy/db/migrate", __dir__) ]
ActiveRecord::Migrator.migrations_paths << File.expand_path("../db/migrate", __dir__)

begin
  ActiveRecord::Migration.maintain_test_schema!
rescue ActiveRecord::PendingMigrationError => e
  puts e.to_s.strip
  exit 1
end

RSpec.configure do |config|
  # rspec-rails only defines fixture_paths= (plural) for Rails >= 7.1; older
  # versions (this gem also supports 6.1) only have the singular fixture_path=.
  if Rails::VERSION::STRING.to_f >= 7.1
    config.fixture_paths = [ "#{::Rails.root}/spec/fixtures" ]
  else
    config.fixture_path = "#{::Rails.root}/spec/fixtures"
  end
  config.use_transactional_fixtures = true
  config.infer_spec_type_from_file_location!
  config.filter_rails_from_backtrace!
end
