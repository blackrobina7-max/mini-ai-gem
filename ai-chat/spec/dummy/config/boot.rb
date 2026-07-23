# Set up gems listed in the Gemfile.
ENV["BUNDLE_GEMFILE"] ||= File.expand_path("../../../Gemfile", __dir__)

require "bundler/setup" if File.exist?(ENV["BUNDLE_GEMFILE"])

# Rails 6.1's ActiveSupport assumes ::Logger and ::BigDecimal are already
# loaded via transitive stdlib requires - Ruby 3.4+ no longer does that
# implicitly (both became bundled, not default, gems), so boot fails before
# Bundler.require ever runs. Harmless no-op on newer Rails/Ruby combos that
# don't need it.
require "logger"
require "bigdecimal"
require "mutex_m"

$LOAD_PATH.unshift File.expand_path("../../../lib", __dir__)
