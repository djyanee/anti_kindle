# Possible improvements and concerns

Ideas that were not built; the concerns raised while designing and building the API, each with what was decided and where it is written down; and how the librarian agent helped decide the library's rules.

## Possible improvements

- **One shape for every error response.** Today only a validation failure has a body of its own: a 422 with `{"errors": [{"field", "code", "message"}]}`. Every other error gets the right status from Rails' defaults, in a different shape: `{"status": 404, "error": "Not Found"}` under `/v1`, a bare 415 for a body that is not JSON, and for an unknown route a body that depends on the request's `Accept` header (empty for plain `curl`). Standardising on one shape, such as RFC 9457 problem details (`application/problem+json`), would let a client handle every failure the same way. Errors raised before a controller runs (unknown routes, unparseable JSON) would need a custom `config.exceptions_app`, and a 500 must never reveal the exception's message.
- **Borrowing as a log of events.** Today a borrowing is one row that is updated when the book comes back: it records when the book was borrowed and, once it is returned, when it came back. Instead, every borrow and every return could be stored as its own row that is never changed afterwards. A book's status would then be read from its most recent event (borrowed, or returned), and its borrowing history would be the list of its events. Nothing would be overwritten, so the record of what happened at the desk would be complete. In exchange, working out a book's status means finding its latest event, and the rule that a book is out with only one reader at a time can no longer be a unique index on open borrowings: it needs another guarantee, such as a lock on the book while an event is recorded. This is only a possibility, not a plan.

## Concerns and what was decided

Every concern raised and every "document this" given while the API was designed and built, from all its sessions. "Recorded only here" marks the few that had no other written record.

### Books, readers and the library's rules

- **A book is one physical copy, as in a real library.** Copies of one title each have their own serial number. A *Work* grouping the copies of one title is a possible extension. See [`GLOSSARY.md`](../GLOSSARY.md) (Book).
- **Deleting a book erases its whole borrowing history, even while it is borrowed.** Accepted knowingly as bad behaviour. The better design, a table of erase, withdraw or refuse depending on the book's history, is in [ADR 0005](adr/0005-deleting-a-book-erases-its-borrowing-history.md).
- **A book is addressed by its id, not its serial number.** Otherwise a delete aimed at a book already gone could destroy a newer book added under the freed serial number. See [ADR 0005](adr/0005-deleting-a-book-erases-its-borrowing-history.md).
- **No database check constraints.** Rules are enforced by model validations only. Constraints must be added before anything writes past the models, such as an import or bulk SQL. See [ADR 0006](adr/0006-rules-are-enforced-by-model-validations-only.md).
- **Sorting the list is a separate feature.** The list is in the order the books were added. See [the sorting issue](../.scratch/book-list-sorting/issues/01-sort-the-book-list.md) and [`docs/library.md`](library.md).
- **Control characters in a title or author are not checked.** A NUL character in the middle of a title, an author or a serial number, or of a serial number searched for, answers 500 instead of 422; one at either end is trimmed away. See the Out of Scope section of [the chunk 2 spec](../.scratch/02-books/spec.md).
- **A book is found with a plain `Book.find`**, so an id written oddly, such as `1abc` or `01`, reaches book 1. A strict check was built and removed as more than needed. See the Routes section of [the chunk 2 spec](../.scratch/02-books/spec.md).
- **Readers come only from the seed data.** Registering readers through the API is a separate feature. See [the reader registration issue](../.scratch/reader-registration/issues/01-register-readers.md).
- **A reader's email is checked for format and is unique ignoring case.** It is lowercased before saving. See [ADR 0006](adr/0006-rules-are-enforced-by-model-validations-only.md) and [`app/models/reader.rb`](../app/models/reader.rb).
- **The six-digit rule is written out twice, for a serial number and a library card number, not extracted.** It is simple enough that repeating it does no harm, and a shared rule would have to be rewritten for both numbers if either changed. See [`app/models/book.rb`](../app/models/book.rb) and [`app/models/reader.rb`](../app/models/reader.rb).
- **There is no returns box.** Borrowings and returns are recorded on the day they happen, at the desk. See [`docs/library.md`](library.md).
- **"Borrow" is the word**, not loan, lend or check out. See [`GLOSSARY.md`](../GLOSSARY.md).

### The API

- **Routes are under `/v1`, with no `/api`**, since the app is an API only. The health check, `/up`, stays at the root. See the README's [conventions](../README.md#conventions).
- **Only JSON request bodies are accepted.** Anything else gets a 415. See the README's [conventions](../README.md#conventions).
- **Alba and Pagy are not needed.** Both are conveniences, and either should be weighed carefully when a real project's stack is chosen. Pagy's lenient defaults set the list's behaviour. See [ADR 0007](adr/0007-alba-and-pagy-are-conveniences-not-requirements.md).
- **A book shows only `id`, `serial_number`, `title`, `author` and `status`.** More fields, such as timestamps, can be rendered when they are needed. Recorded only here.
- **Every validation error is a 422.** It names the field and a stable code; a reference is reported under its association's name (`book`, `reader`). See the README's [conventions](../README.md#conventions).
- **Error responses come in more than one shape.** See [one shape for every error response](#possible-improvements) above.
- **SQL injection through the serial number filter.** It is not possible: the filter is a hash condition, sent to Postgres as a bound parameter. Recorded only here.

### Borrowing, dates and time zones

- **The due date is computed from the borrow time, not stored.** If the 30-day rule changes, that logic has to change, and every borrowing's due date moves with it. See [ADR 0008](adr/0008-the-due-date-is-computed-not-stored.md).
- **Time zones are probably more than the problem needs**, since the library is in one place. The zone is set explicitly to `Europe/Warsaw` (Wrocław), so dates do not depend on where the server runs. See [ADR 0008](adr/0008-the-due-date-is-computed-not-stored.md).
- **API clients must know that dates and times are Warsaw's.** `due_on` carries nothing to say so. See [ADR 0008](adr/0008-the-due-date-is-computed-not-stored.md) and the README's [dates and times](../README.md#dates-and-times).
- **Two returns of one borrowing sent at the same moment are not locked against.** Both succeed, and the book is returned either way. See [`app/operations/books/return.rb`](../app/operations/books/return.rb).
- **Borrowing data appears only when one book is shown.** The list shows each book's status alone. See [the chunk 3 spec](../.scratch/03-borrow-and-return/spec.md).
- **The list preloads open borrowings with `includes`**, two queries a page. An `EXISTS` subquery could make it one if that ever matters. See [`app/queries/books_query.rb`](../app/queries/books_query.rb).
- **A book's borrowings are deleted with `delete_all`, not `destroy`.** Switch to `destroy` if a borrowing gains callbacks or associations of its own. See [`app/models/book.rb`](../app/models/book.rb).
- **Borrowings could be a log of events.** See [borrowing as a log of events](#possible-improvements) above.

### A book's history

- **Show returns the whole history, unpaged.** If histories grow large, the move is a separate, paged `GET /v1/books/:id/borrowings`. See [`app/resources/book_details_resource.rb`](../app/resources/book_details_resource.rb).
- **The history is ordered by `created_at`, newest first**, tied by id. See [`app/queries/book_details_query.rb`](../app/queries/book_details_query.rb).
- **A past borrowing shows the reader as their record is now**, not a copy. If readers can ever be edited, old entries will show the new name and email. See [`app/resources/book_details_resource.rb`](../app/resources/book_details_resource.rb) and [the reader registration issue](../.scratch/reader-registration/issues/01-register-readers.md).
- **The open borrowing is kept as `borrowing` beside `borrowing_history`, without adding two queries.** It is taken from the loaded history, so show runs three SQL queries, not five, and a spec pins the count. See [the chunk 4 spec](../.scratch/04-book-history/spec.md).
- **Inside a book's show, a borrowing's `book_id` and the open one's `returned_at` are not needed.** They are kept so that a borrowing has one shape everywhere. See [`app/resources/book_details_resource.rb`](../app/resources/book_details_resource.rb).

### Reminders

- **A daily sweep, not jobs scheduled per borrowing.** Scheduled jobs stay queued when the data changes, and would need extra work to remove or reschedule. See [ADR 0009](adr/0009-reminders-are-sent-by-a-daily-sweep.md).
- **Sent reminders are not recorded**, so a reader can get one twice. A history of sent emails belongs in Datadog or another monitoring service. See [ADR 0010](adr/0010-sent-reminders-are-not-recorded.md).
- **A day missed during an outage is skipped.** It must be checked and swept by hand after the outage. See [ADR 0009](adr/0009-reminders-are-sent-by-a-daily-sweep.md) and the README's [reminders and operations](../README.md#reminders-and-operations).
- **One reminder groups only a reader's books with the same due date.** See [ADR 0009](adr/0009-reminders-are-sent-by-a-daily-sweep.md).
- **With many emails, sending should be split into batches.** See [ADR 0009](adr/0009-reminders-are-sent-by-a-daily-sweep.md).
- **No retries until a mail provider is chosen.** Then add them only for the failures its configuration and responses mark as temporary: retrying an address that does not exist is pointless. See [ADR 0010](adr/0010-sent-reminders-are-not-recorded.md).
- **No real email is sent.** Each reminder is written to a file in `tmp/mails`; `letter_opener_web` was dropped. See [the chunk 5 spec](../.scratch/05-reminders/spec.md).
- **Polish letters look wrong in those files.** The files are encoded as quoted-printable, which a mail client reads correctly, so they are left as they are. See the README's [seeing a reminder now](../README.md#seeing-a-reminder-now).
- **The seed data covers every case a book and a reminder can be in**, dated from the day the seeds ran. See [`db/seeds.rb`](../db/seeds.rb) and the README's [seed data](../README.md#seed-data).

### Running and delivering it

- **One database in every environment, and why.** See [ADR 0001](adr/0001-single-database.md).
- **Secrets are handled as they would be for a real production app**: generated on first start, never committed, and the undecryptable `config/credentials.yml.enc` removed. See [ADR 0004](adr/0004-secrets-generated-on-first-start.md).
- **Plain HTTP under compose, for local use only.** See [ADR 0002](adr/0002-plain-http-under-compose.md).
- **`/up` stays Rails' built-in check** and does not query the database. See [ADR 0003](adr/0003-health-check-does-not-query-the-database.md).
- **Thruster is kept in an API-only app.** It is already in the generated image, costs nothing, and compresses JSON responses. Recorded only here; [the chunk 1 spec](../.scratch/01-compose-skeleton/spec.md) records that it is kept.
- **The seed data loads on the first `docker compose up` only**, when the database is empty. See the README's [seed data](../README.md#seed-data).
- **CI runs `bin/ci` as two jobs, the tests and the other checks, beside the smoke job.** See the README's [development](../README.md#development).
- **The repo is public, and only its owner can change it.** `main` refuses force pushes and deletion, for the owner too. Recorded only here.

### Code and tests

- **Keep it simple, the Rails way.** No overridden `save`, a plain `Book.find`, Rails' own error responses, query objects (`BooksQuery`, `BookDetailsQuery`) and operations (`Books::Add`, `Books::Borrow`, `Books::Return`), and no tricks such as setting an association's target. See the "Changes from the design" notes in [the chunk 2 spec](../.scratch/02-books/spec.md) and [the chunk 4 spec](../.scratch/04-book-history/spec.md).
- **Rules are tested through the HTTP requests a client sends, and the book's and reader's rules in model specs as well.** See `spec/requests/` and `spec/models/`.
- **The librarian agent is the user's to consult**, never run by the coding agent. See [how the librarian agent was used](#how-the-librarian-agent-was-used) below.

## How the librarian agent was used

### Why

The brief says what the tool must do but not how a library works, and many of the business rules turn on that: whether two copies of a book share a serial number, what deleting a book means once it has been borrowed, what to enter for a book with no author. Rather than guess, or let the coding agent answer from its own assumptions, a librarian agent was built to ask. It explains how the library works; the decision stays with the developer.

It started as "an experienced librarian who is also the product owner". The product-owner part was dropped while it was designed, so that the agent would explain and never decide scope.

### How it is set up

- **The agent**, [`.claude/agents/librarian.md`](../.claude/agents/librarian.md), is a senior circulation librarian with twenty years on the desk, at the fictional library described in [`docs/library.md`](library.md): one branch in a town of about 30,000, about 45,000 books, nine staff.
- **It is a subagent with a fresh context, kept away from the code.** It is told to read only `docs/library.md`, `GLOSSARY.md` and the ADRs, and has no tool that can change a file, so it answers in library terms (copies, loans, readers, shelves) rather than describing the schema back.
- **Every answer has the same shape.** It gives the answer, then every rule it rests on, each labelled *common practice* (what most libraries do) or *our choice* (this library's own rule, which another library could change). It then lists the "our choice" rules missing from `docs/library.md`, and up to four related cases nobody asked about. When a question assumes something untrue of libraries, it corrects that first.
- **`docs/library.md` keeps it consistent between runs.** It holds the library's profile, the facts fixed by the brief, and the rules chosen so far, each dated, and the librarian treats them as settled. A rule is added only when the developer asks; changing a line changes the rule. Two test questions asked when the agent was created gave answers that contradicted each other, which showed why one file of recorded rules is needed.

### Who runs it

The developer, never the coding agent. During the chunk 2 grilling the coding agent consulted the librarian itself, and the developer stopped it: the librarian is the developer's, to be used as context for their own decisions. [`CLAUDE.md`](../CLAUDE.md) and the agent's description now say so. A question that turns on library practice is marked 📚 in a grilling session and put to the developer, who may consult the librarian and bring its answer back.

### What it was asked, and what came of it

- **Two copies of the same book** (2026-12-08). Every copy has its own serial number: the number belongs to the physical copy, not the title. A book in this tool is therefore one copy, as [`GLOSSARY.md`](../GLOSSARY.md) defines it.
- **The chunk 2 answers, checked against library practice** (2026-12-08), with the librarian's role taken on in a session of its own:
  - **Serial numbers**: staff supply them from the label, they are kept exactly as printed and never padded, and they never change.
  - **Deleting a book**: erase a book never borrowed, withdraw one borrowed before so its history survives, and refuse one out on loan.
  - **Title and author**: free text, spaces tidied, at most 255 characters. Not every book has a personal author, so staff enter the editor, the organisation or "Anonymous", which the seed data shows.
  - **List order**: author, title, then serial number.

  Each set was added to `docs/library.md` as dated rules, at the developer's request. The grilling answers were then checked against the file.
- **What the developer decided differently.** Deleting always erases the book and its whole history: the librarian's withdraw-or-refuse table is recorded in [ADR 0005](adr/0005-deleting-a-book-erases-its-borrowing-history.md) as the better design, not built. The list is in the order books were added, with sorting left as a separate feature. Some 2026-12-08 rules were replaced by 2026-12-09 ones while chunk 2 was built (`000000` accepted; spaces trimmed at the ends only). Each change is a dated line in `docs/library.md`.
- **From chunk 3 on, no question needed the librarian.** The 2026-12-09 rule that there is no returns box came from the developer's own answer, recorded at their request.
