# frozen_string_literal: true

require "simplecov"
require "coverage/badge"

SimpleCov.start do
  minimum_coverage 95
  # SimpleCov 1.x renamed add_filter to skip; Ruby 3.2 resolves to 0.22.
  respond_to?(:skip) ? skip("/spec/") : add_filter("/spec/")
  self.formatters = SimpleCov::Formatter::MultiFormatter.new(
    [
      SimpleCov::Formatter::HTMLFormatter,
      Coverage::Badge::Formatter
    ]
  )
end

SimpleCov.at_exit do
  SimpleCov.result.format!
  # rubocop: disable-next RSpec/Output
  puts "Coverage: #{SimpleCov.result.covered_percent.round(2)}%"
  badge = File.expand_path("../coverage/badge.svg", __dir__)
  FileUtils.mv(badge, File.expand_path("../docs/badges/coverage_badge.svg", __dir__)) if File.exist?(badge)
end

require "rspec/its"
require "tmpdir"
require "stringio"
require "yard-gfm"

Dir[File.join(__dir__, "support", "**", "*.rb")].each { |file| require file }

RSpec.configure do |config|
  config.example_status_persistence_file_path = ".rspec_status"
  config.disable_monkey_patching!
  config.order = :random
  Kernel.srand config.seed

  config.expect_with :rspec do |expectations|
    expectations.syntax = :expect
  end

  config.include FixtureProject, :fixture_project
end
