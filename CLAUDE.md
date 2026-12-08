## Project brief

A simple API for a library management system. Library staff use it to track and update the status of books the library owns.

Requirements:

- Ruby on Rails, with PostgreSQL as the database.
- Delivered with a docker-compose script: running `docker compose up` must result in a working application.
- No user authentication or authorization.
- No real emails: logging the email payload or using a mailer preview is enough.
- Everything else (gems, third-party tools, approach) is our choice.

## Agent skills

### Librarian

The `librarian` subagent is the user's to consult. Do not run it yourself. When a question turns on how a library operates, put the question to the user, who may consult the librarian and bring its answer back as context for the decision. Add a rule to the Rules section of `docs/library.md`, dated, only when the user asks.

### Issue tracker

Issues and specs are local markdown files under `.scratch/<feature>/`. See `docs/agents/issue-tracker.md`.

### Triage labels

Uses the five default triage roles (`needs-triage`, `needs-info`, `ready-for-agent`, `ready-for-human`, `wontfix`), recorded as `Status:` lines in issue files. See `docs/agents/triage-labels.md`.

### Domain docs

Single-context: one `GLOSSARY.md` and `docs/adr/` at the repo root. See `docs/agents/domain.md`.
