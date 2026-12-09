# Library API: work chunks

The index for the whole build. Each chunk is a vertical slice that can be exercised with `curl` against `docker compose up`.

Order: 1 → 2 → 3, then 4 and 5 in either order, then 6.

## Working a chunk

One session per chunk:

1. Read this file, the specs of earlier chunks, `GLOSSARY.md`, `docs/adr/` and `docs/library.md`.
2. Grill the chunk with `/mattpocock-skills:grill-with-docs`. Library-practice questions go to the `librarian` subagent; its answer comes back to the user with the decision still open, and its "Our choice" rules are added to `docs/library.md`, dated.
3. Write the spec with `/mattpocock-skills:to-spec`, in the same session, to the path listed under the chunk.
4. Update the chunk's `Status:` line here.

Status values: `not grilled`, `specced`, `built`.

## 1. Compose skeleton

Status: built
Spec: `.scratch/01-compose-skeleton/spec.md`

`docker-compose.yml` with Postgres and the app. `docker compose up` on a fresh clone creates the database, migrates and answers `/up`.

- Decided here and binding on later chunks: one database in every environment, compose runs the production image for delivery only, secrets are generated on first start, and a smoke script is rerun after every chunk. See ADRs 0001 to 0004.
- Solid Queue is left installed but unwired for chunk 5.

## 2. Books: add, delete, list

Status: built
Spec: `.scratch/02-books/spec.md`

Book model (six-digit serial number, title, author), its endpoints, and the JSON error format. Every book shows as available for now. Sets the API conventions the rest follows.

- Raise here, not in chunk 3: what deleting a book means when it is on loan or has borrowing history. The delete endpoint is built in this chunk.
- Decided here and binding on later chunks: routes under `/v1`, resources addressed by a never-reused id, validation errors as `{"errors": [{"field", "code", "message"}]}` with other errors left to Rails, only JSON request bodies (415 otherwise) and JSON responses under `/v1`, list responses as `{"<items>": [...], "pagination": {...}}` paged with Pagy, JSON rendered with Alba, and rules enforced by model validations only. Show (`GET /v1/books/:id`) is built here too; chunk 4 adds history to it. See ADRs 0005 to 0007.

## 3. Borrow and return

Status: built
Spec: `.scratch/03-borrow-and-return/spec.md`

Reader model (six-digit card number, name, unique email). Borrowing (book, reader, borrowed at, due date, returned at). Borrow and return endpoints, a database-level guarantee of one open borrowing per book, and the list shows available or borrowed.

- Raise here: how readers get into the system. The brief lists no reader endpoints, but borrowing needs readers.
- Found in chunk 1: seeds run when compose first prepares an empty database, and not again on a restart. Write them so that running twice is safe.
- Decided here and binding on later chunks: readers come only from seeds and can be listed, borrowings are named by id and returned through `/v1/borrowings/:id/return`, the library's time zone is `Europe/Warsaw`, and the due date is computed, not stored. See ADR 0008 and the amended ADR 0006.

## 4. Book detail with history

Status: built
Spec: `.scratch/04-book-history/spec.md`

One book with all its borrowings: borrow date, return date, reader's data.

- Decided here and binding on later chunks: show keeps `borrowing` and adds `borrowing_history`, every borrowing newest first, unpaged; show runs three SQL queries, pinned by the one spec allowed to count queries.

## 5. Reminders

Status: built
Spec: `.scratch/05-reminders/spec.md`

The two reminder emails (3 days before the due date, and on the due date) sent to readers with unreturned books. Reminders are rendered to files in `tmp/mails`, in development and, under compose, inside the `web` container; nothing is sent.

- Corrected 2026-12-09 while grilling: "never twice" was dropped (ADR 0010), and delivery is not logged.

- Raise here: the reminder mechanism decides whether compose needs a job worker, which adds to chunk 1's compose file.

## 6. Delivery pass

Status: built
Spec: `.scratch/06-delivery-pass/spec.md`

README with run instructions and example requests, seeds, a clean-clone `docker compose up` check, CI green.

- Found in chunk 3: the README must tell API clients that dates and times are the library's, in `Europe/Warsaw`, and that `due_on` is a Warsaw date (ADR 0008).
- Done early, in chunk 5 (2026-12-09): seeded books and borrowings, one or more of every catalogue and reminder case, dated from the day the seeds run; a rerun erases the seeded books' borrowings and redates them. `spec/db/seeds_spec.rb` checks that today's sweeps send exactly the seeded reminders, replacing chunk 3's "no spec for seeds". The README should list the cases, or point to `db/seeds.rb`.
- Found in chunk 5: the README's operator section must say how to check for days missed during an outage and sweep them by hand (ADRs 0009 and 0010), and how to see a reminder: in `tmp/mails`, under compose with `docker compose exec web`, since nothing is sent.

## Unscheduled follow-ups

- Sorting the book list: `.scratch/book-list-sorting/issues/01-sort-the-book-list.md`. Chunk 2 lists books in the order they were added.
- Registering readers through the API: `.scratch/reader-registration/issues/01-register-readers.md`. Chunk 3 puts readers in with seeds only.
- Lists of borrowings, across books and for one reader: `.scratch/borrowing-lists/issues/01-list-borrowings.md`. Chunk 4 shows only one book's history.
- The first CI run on GitHub: `.scratch/github-remote/issues/01-first-ci-run.md`. Chunk 6 proved the workflow's commands on the developer's machine; the repo has no remote yet.
