# First CI run on GitHub

Status: needs-triage

The repo has no git remote, so `.github/workflows/ci.yml` has never run. Chunk 6 proved its commands on the developer's machine instead: `bin/ci` with `CI_STEPS=checks`, with `CI_STEPS=tests` in the `tests` job's environment against a throwaway `postgres:18` started from nothing, `bin/smoke`, and `actionlint` on the workflow.

## What to do

- Create the GitHub remote and push `main`.
- Check that all three jobs pass: `checks`, `tests` and `smoke`.
- The `smoke` job runs from a fresh checkout on amd64, so it is also the clean-clone check on an architecture the developer's machine (arm64) does not test.

## What was not proved locally

- That `ruby/setup-ruby` can install the Ruby in `.ruby-version` (4.0.10) with the bundler cache.
- The `tests` job's Postgres service on port 5432. Locally the throwaway container was published on another port, since the host's own Postgres holds 5432; everything else in the job's environment was the same.
- That `bin/bundler-audit` can fetch its advisory database on a fresh runner.

## Comments
