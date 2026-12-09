# Spec: Delivery pass

Status: ready-for-agent

Chunk 6 of the library API. See the chunk index in `.scratch/chunks.md`. Decisions recorded as ADRs are cited by number; library rules are in `docs/library.md`; terms are as defined in `GLOSSARY.md`.

## Problem Statement

The API is built: books, readers, borrowing and returning, a book's history and the reminders all work under `docker compose up`. A reviewer who clones the repo still cannot use it without reading the code. The README says how to start the stack and nothing else: no endpoint, no example request, no word about the seeded data, the time zone every date is in, how to see a reminder, or what to do after an outage. Nobody has yet started the stack from a fresh clone of the committed files, so a file that exists only on the developer's disk could break it. And the CI workflow has never run: the repo has no remote, and the workflow's jobs call the tools one by one, so they and `bin/ci` can drift apart.

## Solution

The README becomes the reviewer's and the operator's guide: how to run the stack, a walkthrough on the seeded data, every endpoint with a real request and response, the seeded cases, how reminders are sent and seen, how to cover days missed during an outage, how to develop on the host, and where the design records are. Every response in it is copied from a run against a stack started from a fresh clone, so the README is checked against what ships.

`bin/ci` stays the one list of checks. GitHub Actions runs it in two jobs, the static checks and the tests, beside the smoke job. The repo still has no remote, so "green" means the same commands passing on this machine, in the environment the jobs set up, and the first run on GitHub is left as a follow-up.

## User Stories

1. As a reviewer, I want the README to tell me what the API is in one paragraph, so that I know what I am looking at before I run it.
2. As a reviewer, I want to know that the first start builds the image and takes a few minutes, so that I do not think it has hung.
3. As a reviewer, I want a walkthrough on the seeded data, from finding a reader to deleting a book, so that I can try every function in a few minutes.
4. As a reviewer, I want every endpoint listed with a `curl` command and its response, so that I can call it without reading the code.
5. As a reviewer, I want the responses in the README to be ones the API really gave, so that what I see matches what I get.
6. As a reviewer, I want the statuses and error codes each endpoint can answer with, so that I can tell its failures apart.
7. As a reviewer, I want the API's conventions in one place (`/v1`, JSON bodies only, ids never reused, paging, the error format), so that I can predict an endpoint I have not tried.
8. As an API client, I want to be told that dates and times are the library's, in `Europe/Warsaw`, and that `due_on` is a Warsaw date with no offset, so that I do not compare it with my own day and get it wrong around midnight (ADR 0008).
9. As a reviewer, I want the seeded cases listed, so that I know which reader gets which reminder today and which book has a history.
10. As a reviewer, I want to know the seeds are dated from the day they ran, and how to redate them, so that the reminder cases still hold when I come back on another day.
11. As a reviewer, I want to be warned that redating the seeds erases borrowings I made on seeded books, so that I do not lose them by surprise.
12. As a reviewer, I want to run today's sweep by hand and read the reminders it wrote, so that I can see them without waiting for 08:00.
13. As a reviewer, I want to know that a sweep run by hand repeats that morning's reminders, and that the files are gone after `docker compose down`, so that neither surprises me.
14. As an operator, I want the README to tell me how to work out which days an outage missed, so that readers who were not reminded can still be (ADR 0009).
15. As an operator, I want to be told which missed days to sweep and which to skip, so that I never send a reminder that says "due today" for a book due days ago, or one after the due date, which the library does not send.
16. As an operator, I want the command to sweep one day, so that I can cover a missed day without reading the code.
17. As a developer, I want the README to say how to set up and test on my own machine, so that I can work on the code without the compose stack.
18. As a developer, I want `bin/ci` to stay the one list of checks, run the same on my machine and on GitHub, so that the two never drift apart.
19. As a developer, I want the tests and the static checks in separate CI jobs, so that I see which kind of check failed and the checks do not wait for a database.
20. As a developer, I want a misspelled group of CI steps to fail, so that a job that runs nothing never reports green.
21. As a developer, I want `bin/ci` proved in the environment the tests job sets up, from a fresh database, so that the first run on GitHub does not fail on setup.
22. As a developer, I want the workflow file linted, so that a typo in it is caught before it first runs.
23. As a reviewer, I want the stack proved from a fresh clone of the committed files, so that nothing that exists only on the developer's disk keeps it working.
24. As a developer, I want that check to leave my own stack and its data untouched, so that I can run it at any time.
25. As a maintainer, I want the README to point to the glossary, the library's rules and each ADR, so that the reasons for each choice can be found.
26. As a maintainer, I want the first CI run on GitHub recorded as a follow-up, so that it is not forgotten once the remote exists.
27. As a maintainer, I want ADR 0009 to say how missed days are found and which to sweep, so that the README and the decision agree.

## Implementation Decisions

### Scope

- The README, the clean-clone check and CI, plus fixing whatever those checks turn up. No general tidy-up of generated files or comments.
- Seeds are done (chunk 5) and are not changed here, unless the clean-clone check shows they must be.
- `bin/smoke` is unchanged.

### README

One `README.md`, no separate documentation files, in English, in this order:

1. **What it is**: one paragraph.
2. **Run it**: the existing section, kept, with a note that the first start builds the image and takes a few minutes.
3. **Try it**: a walkthrough on the seeded data. Find a seeded reader by card number, list the books, find one by serial number, borrow it, show it, return it, see its history, delete it. Ids are taken from earlier responses, never assumed. Then see a reminder (see Reminders below).
4. **API**:
   - A table of every endpoint: `GET /v1/books` (with `?serial_number=` and `?page=`), `POST /v1/books`, `GET /v1/books/:id`, `DELETE /v1/books/:id`, `GET /v1/readers` (with `?card_number=`), `POST /v1/borrowings`, `POST /v1/borrowings/:id/return`, and `/up`.
   - Each endpoint gets a `curl` command and a shortened response, and the statuses and error codes it can answer with, from the chunk specs.
   - The conventions: routes under `/v1`; JSON request bodies only, 415 otherwise, a bare return needing no body; resources addressed by an id that is never reused; lists as `{"<items>": [...], "pagination": {...}}`, 20 per page, the six paging keys, a bad page read as 1, a page past the end empty; validation errors as a 422 with `{"errors": [{"field", "code", "message"}]}` and the codes `blank`, `invalid`, `taken`, `too_long` and `already_returned`; other errors as Rails answers them.
   - **Dates and times**: they are the library's, in `Europe/Warsaw`. Timestamps carry their offset, `+01:00` in winter and `+02:00` in summer. `due_on` is a Warsaw calendar day, 30 days after the day the book was borrowed, with nothing in it to say so; a client in another zone that compares it with its own today can be a day out around midnight (ADR 0008).
   - No OpenAPI file and no Swagger UI.
5. **Seed data**:
   - A short table: the reminder cases by reader (who gets a due-soon or due-day reminder today, who gets both, and who gets nothing, and why), and the notable catalogue cases (`000000`, the three copies of Lalka, `004512`'s history, the books with no personal author or an organisation as author).
   - The seeds are dated from the day they ran. `docker compose exec web bin/rails db:seed` redates them, and erases every borrowing on a seeded book, including those made through the API.
   - A pointer to `db/seeds.rb` for the details.
6. **Reminders and operations**: see below.
7. **Development**: the host's Ruby (4.0.10) and Postgres 18; `bin/setup`, `bin/rspec`, `bin/ci` and `bin/smoke`; that compose is the delivery artifact only (chunk 1); what the CI workflow runs (its three jobs). No CI badge until the repo has a remote.
8. **Design records**: pointers to `GLOSSARY.md` and `docs/library.md`, and each ADR in one line.
9. **Possible improvements**: the existing section, kept.

Every response in the README is copied from the clean-clone run (see below), shortened where it is long, never typed by hand.

### Reminders and operations (README)

- **When they are sent**: two sweeps at 08:00 every day, Wrocław time, inside the `web` container; nothing is sent, each reminder is written to `tmp/mails/<address>` in the container (chunk 5).
- **Seeing a reminder now**: run today's sweeps by hand with `docker compose exec web bin/rails runner 'SendDueSoonRemindersJob.perform_now; SendDueDayRemindersJob.perform_now'`, then `docker compose exec web ls tmp/mails` and `docker compose exec web cat tmp/mails/<address>`. If 08:00 has passed, these reminders repeat that morning's (ADR 0010). The files are gone after `docker compose down`, which removes the container.
- **Finding missed days**: Solid Queue does not catch up a missed run, and its record of each run is deleted with the finished job after a day, so nothing in the stack shows which days were swept. Work from the outage window instead: every day whose 08:00 Wrocław time fell while the stack was down was missed, today included if the stack came back after 08:00.
- **Which missed days to sweep**: for each missed day *d*, run the due-soon sweep for *d* only if *d* + 3 is still after today, and the due-day sweep for *d* only if *d* is today. Skip the rest: those books are due today, which today's sweep covers, or already overdue, and the library sends no overdue notices. A due-day reminder always says "today", so one sent on a later day would be false.
  - This corrects chunk 5's "sweep the missed day by hand", which would have sent both.
- **Sweeping a day**: the command for one day and one kind, such as `docker compose exec web bin/rails runner 'SendDueSoonRemindersJob.perform_now(Date.new(2026, 12, 9))'`. The runner's exit loses nothing: the email jobs are in Solid Queue and the worker sends them. A reader already reminded for that day is reminded again (ADR 0010).
- A link to ADRs 0009 and 0010.

### CI

- **`config/ci.rb`** tags each step with a group, read from `CI_STEPS`, a comma-separated list:
  - `checks`: RuboCop, bundler-audit and Brakeman, needing no database.
  - `tests`: Setup (`bin/setup --skip-server`) and RSpec.
  - Unset, it means both: `bin/ci` on a developer's machine runs the same steps in the same order as today.
  - A group it does not know stops the run with an error, before any step runs.
- **`.github/workflows/ci.yml`** has three jobs, run in parallel:
  - `checks`: checkout, `ruby/setup-ruby` with the bundler cache, `bin/ci` with `CI_STEPS=checks`. It replaces `scan_ruby` and `lint`; their RuboCop cache and GitHub annotation output go.
  - `tests`: the Postgres 18 service as today (trust authentication), checkout, Ruby, `bin/ci` with `CI_STEPS=tests` and `DATABASE_URL`. It replaces `test`. The job's environment, not `bin/ci`, makes the setup prepare the test database, and the test database must hold no seeds, since the specs count books and readers. With `DATABASE_URL` set, a development `db:prepare` skips the test database; finding the environment that works is the builder's, and the local run below checks it.
  - `smoke`: unchanged, `bin/smoke`.
- No git remote is created.

### Green, with no remote

The chunk's CI is green when all of these pass on this machine:

- `bin/ci` with `CI_STEPS=tests` and the `tests` job's environment, against a throwaway `postgres:18` container started for the run with a fresh database, as the runner starts. The container is removed afterwards.
- `bin/ci` with `CI_STEPS=checks`.
- `bin/ci` with `CI_STEPS` unset, as a developer runs it.
- `bin/ci` with an unknown group, such as `CI_STEPS=check`, failing before any step.
- `bin/smoke`.
- `actionlint` on the workflow, run once from its Docker image, so nothing is installed.

### Clean-clone check

Run once, after the README and CI changes are committed:

1. `git clone` the repo into a temporary folder. A clone has only committed files, so an ignored local file, such as `config/master.key`, cannot hide a missing one.
2. Run `bin/smoke` from the clone.
3. Start a stack from the clone under its own project name and port (`COMPOSE_PROJECT_NAME=anti_kindle_clone API_PORT=3100 docker compose up`). The developer's own `anti_kindle` volumes, which exist, are never touched; a plain `docker compose up` would reuse them, since the compose file names the project.
4. Walk the README's "Try it", API and reminder commands against it, with the port changed, and paste the responses into the README.
5. Remove that stack with `docker compose down -v` under the same project name, and the temporary folder.
6. Commit the README with the real responses.

If any step fails because of something only the developer's disk had, the fix is part of this chunk.

### Documentation

- **ADR 0009 amended**, dated: missed days are found from the outage window, because Solid Queue's record of each run is deleted with its job after a day; for each missed day the due-soon sweep is run only if its due date is still after today, and the due-day sweep only if the missed day is today, because a due-day reminder always says "today" and anything after the due date would be an overdue notice. The README's operator section links to it.
- **A follow-up**, `.scratch/github-remote/issues/01-first-ci-run.md` (`Status: needs-triage`): create the remote, push `main`, and check that all three jobs pass on GitHub, where the smoke job is also the clean-clone check on amd64. Listed under Unscheduled follow-ups in `.scratch/chunks.md`.
- `.scratch/chunks.md`: chunk 6's `Status:` set to `built` when done.

## Testing Decisions

A good test checks what someone outside can observe. Here that is the stack's responses to the README's own commands, and the exit status of each CI command. Nothing asserts on the README's text or the workflow's layout.

- **The README is tested by running it**: its responses come from the clean-clone run, so a command that does not work cannot reach the README. There is no spec that reads the README.
- **CI** is tested by running each `CI_STEPS` group as listed under Green, the `tests` group from a fresh database in the job's environment, and by `actionlint`.
- **The clean-clone check** is the only test that the committed files alone give a working stack, until the first CI run on GitHub.
- **No new specs.** `spec/db/seeds_spec.rb` (chunk 5) already pins the seeded reminder cases the README lists.

Prior art: `bin/smoke` for driving a stack under its own project name and port; `.scratch/05-reminders/spec.md` for the sweep commands; each chunk spec's routes, error codes and examples for the API section.

## Out of Scope

- Creating a git remote or pushing (the follow-up above).
- A CI badge.
- OpenAPI, Swagger UI or any generated API documentation.
- A general tidy-up of generated files, comments or configuration.
- Changing the seeds, the smoke script or the reminder mailer.
- Keeping Solid Queue's finished jobs longer to record which days were swept (ADR 0010).
- A due-day reminder that names its date when sent on a later day.
- Catching up missed days automatically (ADR 0009).

## Further Notes

Decided while grilling this chunk, on 2026-12-09:

- GitHub Actions runs `bin/ci`, split into a `checks` job and a `tests` job by a `CI_STEPS` group on each step in `config/ci.rb`; the smoke job stays a third job. `bin/ci` with nothing set is unchanged.
- No remote yet: green is proved on this machine, in the `tests` job's environment against a throwaway `postgres:18`, plus `bin/smoke` and `actionlint`. The first run on GitHub is a follow-up.
- The README's responses are copied from a run against a stack started from a fresh clone, under its own project name and port.
- Missed days are found from the outage window, and only days whose reminders are still true are swept; ADR 0009 is amended to say so. This corrects chunk 5's guidance.
- Seeing a reminder under compose is part of the README's walkthrough.

Facts checked while grilling:

- The repo has no remote; `gh` is signed in; `act` and `actionlint` are not installed.
- Solid Queue 1.7.2 keeps finished jobs for a day (`clear_finished_jobs_after`), cleared hourly by the recurring task in `config/recurring.yml`; `solid_queue_recurring_executions` is deleted with its job by a cascading foreign key.
- The compose file names its project `anti_kindle`, and the developer's machine has `anti_kindle_db_data`, `anti_kindle_db_secrets` and `anti_kindle_web_secrets` volumes.
- `ReminderMailer#due_day` says "due back today" in its subject and body whatever its due date.
- `bin/setup` runs `bundle install` if needed, `bin/rails db:prepare` and `log:clear tmp:clear`.

No glossary term, no new library rule, and no question needed the librarian.
