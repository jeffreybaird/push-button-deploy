#!/usr/bin/env ruby
# Parse the actual workflows installed by bootstrap, including job dependencies.
require 'yaml'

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
  Array(job['needs']).each { |id| tests += jobs.fetch(id).fetch('steps').map { |s| s['run'] }.join("\n") }
  abort "#{provider}: missing Cargo test gate" unless tests.match?(/cargo test\b/)
end
puts 'macOS workflow triggers, test gates and packaging checks passed'
