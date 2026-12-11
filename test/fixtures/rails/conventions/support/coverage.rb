# frozen_string_literal: true

require "simplecov"

SimpleCov.start do
  enable_coverage :branch
  cover "{app,lib}/**/*.rb"
  command_name ENV.fetch("COVERAGE_SUITE")
  coverage_dir "coverage/#{ENV.fetch("COVERAGE_SUITE")}"
  finalize_merge false
end
