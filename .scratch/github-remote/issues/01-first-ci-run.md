# First CI run on GitHub

Status: resolved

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

- 2026-12-09: Done. The private repo `djyanee/anti_kindle` was created and `main` pushed at `e3a2b81`. The first run, https://github.com/djyanee/anti_kindle/actions/runs/48359255696, passed all three jobs: `checks` (RuboCop, bundler-audit, which fetched its advisory database, and Brakeman), `tests` (`Created database 'anti_kindle_test'`, 145 examples, 0 failures, against the Postgres service on 5432) and `smoke` (`Smoke passed.` on amd64). `ruby/setup-ruby` installed Ruby 4.0.10 from `.ruby-version` with the bundler cache. Everything listed under "What was not proved locally" is now proved.
