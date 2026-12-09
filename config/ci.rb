# frozen_string_literal: true

# Run using bin/ci

# Every step belongs to one group: `checks` need no database, `tests` do. CI_STEPS, a comma-separated list of
# groups, chooses which groups run, as the GitHub workflow's jobs do; unset, every step runs. Steps run in the
# order below either way. A group this file does not know stops the run before any step, so a misspelled group
# can never make a job that runs nothing and reports green.
known_groups = %w(checks tests)
groups = ENV.fetch("CI_STEPS", known_groups.join(",")).split(",").map(&:strip)
unknown_groups = groups - known_groups
abort "CI_STEPS names no group. The groups are: #{known_groups.join(", ")}." if groups.empty?
if unknown_groups.any?
  abort "CI_STEPS names an unknown group: #{unknown_groups.join(", ")}. The groups are: #{known_groups.join(", ")}."
end

CI.run do
  step "Setup", "bin/setup --skip-server" if groups.include?("tests")

  step "Style: Ruby", "bin/rubocop" if groups.include?("checks")

  step "Tests: RSpec", "bin/rspec" if groups.include?("tests")

  step "Security: Gem audit", "bin/bundler-audit" if groups.include?("checks")
  step "Security: Brakeman code analysis", "bin/brakeman --quiet --no-pager --exit-on-warn --exit-on-error" if groups.include?("checks")


  # Optional: set a green GitHub commit status to unblock PR merge.
  # Requires the `gh` CLI and `gh extension install basecamp/gh-signoff`.
  # if success?
  #   step "Signoff: All systems go. Ready for merge and deploy.", "gh signoff"
  # else
  #   failure "Signoff: CI failed. Do not merge or deploy.", "Fix the issues and try again."
  # end
end
