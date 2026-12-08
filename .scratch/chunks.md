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

Status: not grilled
Spec: `.scratch/02-books/spec.md`

Book model (six-digit serial number, title, author), the three endpoints, and the JSON error format. Every book shows as available for now. Sets the API conventions the rest follows.

- Raise here, not in chunk 3: what deleting a book means when it is on loan or has borrowing history. The delete endpoint is built in this chunk.

## 3. Borrow and return

Status: not grilled
Spec: `.scratch/03-borrow-and-return/spec.md`

Reader model (six-digit card number, name, unique email). Borrowing record (book, reader, borrowed at, due date, returned at). Borrow and return endpoints, a database-level guarantee of one open borrowing per book, and the list shows available or borrowed.

- Raise here: how readers get into the system. The brief lists no reader endpoints, but borrowing needs readers.
- Found in chunk 1: seeds run when compose first prepares an empty database, and not again on a restart. Write them so that running twice is safe.

## 4. Book detail with history

Status: not grilled
Spec: `.scratch/04-book-history/spec.md`

One book with all its borrowings: borrow date, return date, reader's data.

## 5. Reminders

Status: not grilled
Spec: `.scratch/05-reminders/spec.md`

The two reminder emails (3 days before the due date, and on the due date) sent to readers with unreturned books, never twice. Delivery is logged and there is a mailer preview.

- Raise here: the reminder mechanism decides whether compose needs a job worker, which adds to chunk 1's compose file.

## 6. Delivery pass

Status: not grilled
Spec: `.scratch/06-delivery-pass/spec.md`

README with run instructions and example requests, seeds, a clean-clone `docker compose up` check, CI green.
