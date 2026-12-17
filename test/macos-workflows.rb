#!/usr/bin/env ruby
# Parse the actual workflows installed by bootstrap, including job dependencies.
require 'yaml'
require 'shellwords'

root = File.expand_path('..', __dir__)
{'github' => 'macos-latest', 'gitea' => 'macos'}.each do |provider, runner|
  workflow = YAML.load_file(File.join(root, "app/.#{provider}/workflows/ci.rust-macos.yml"))
  events = workflow['on'] || workflow.fetch(true) # YAML 1.1 reads on as true
  abort "#{provider}: bootstrap needs push and dispatch" unless events.key?('push') && events.key?('workflow_dispatch')
  if provider == 'gitea' && events.keys.any? { |key| key.start_with?('pull_request') }
    abort 'untrusted PRs must not run on the self-hosted Mac'
  end

  jobs = workflow.fetch('jobs')
  job = jobs.values.find { |j| j.fetch('steps').any? { |s| s['run'].to_s.include?('scripts/build-macos.sh') } }
  abort "#{provider}: missing bundle build" unless job
  abort "#{provider}: wrong macOS runner" unless job['runs-on'] == runner
  steps = job.fetch('steps')
  upload = steps.index { |s| s['uses'].to_s.include?('upload-artifact@') }
  abort "#{provider}: missing ZIP artifact" unless upload && steps[upload].fetch('with').fetch('path').include?('.zip')
  gate = steps.take(upload).map { |s| s['run'] }.compact.join("\n")
  unless gate.match?(%r{scripts/build-macos\.sh.*ditto\b.*--keepParent}m)
    abort "#{provider}: bundle must be archived before upload"
  end
  tests = gate.split('scripts/build-macos.sh').first
  Array(job['needs']).each { |id| tests = jobs.fetch(id).fetch('steps').map { |s| s['run'] }.join("\n") + "\n" + tests }
  abort "#{provider}: missing Cargo test gate" unless tests.match?(/cargo test\b/)
  checks = tests.split(/cargo test\b/).first.gsub(/\\\n/, ' ').lines.reject { |line| line.strip.start_with?('#') }.join
  abort "#{provider}: missing format gate" unless checks.match?(/cargo fmt\b[^;\n]*--check\b/)
  clippy = checks.scan(/cargo clippy\b([^;\n]*)/).flatten
  abort "#{provider}: missing Clippy gate" if clippy.empty?
  clippy.each do |command|
    flags, lints = command.split(/\s+--\s+/, 2)
    missing = %w[--workspace --all-targets --all-features --no-deps] - Shellwords.split(flags)
    abort "#{provider}: Clippy missing #{missing.join(' ')}" unless missing.empty?
    args = lints.to_s.gsub(/-([DF])\s+/, '-\1').tr('_', '-')
    abort "#{provider}: warnings must fail" unless args.match?(/(?:-D|--deny[ =])warnings\b/)
    abort "#{provider}: unsafe must be forbidden" unless args.match?(/(?:-F|--forbid[ =])unsafe-code\b/)
  end
end
puts 'macOS workflow triggers, test gates and packaging checks passed'
