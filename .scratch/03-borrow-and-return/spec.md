# Spec: Borrow and return

Status: ready-for-agent

Chunk 3 of the library API. See the chunk index in `.scratch/chunks.md`. Decisions recorded as ADRs are cited by number; library rules are in `docs/library.md`; terms are as defined in `GLOSSARY.md`.

## Problem Statement

Staff can add, list, look up and delete books, but every book shows as available, because the tool knows nothing about readers or borrowings. The desk cannot record that a reader has taken a book away or brought it back, cannot tell from a book's record whether it is out and with whom, and has no due date to give the reader.

## Solution

Readers are in the tool, put there by seeds, and staff can list them and find one by the library card number on their card. Staff can record that a reader borrows an available book, and later record its return. Each book in the list shows whether it is available or borrowed; looking up one book also shows, for a borrowed book, when it was borrowed, when it is due and by whom. A book can only be out with one reader at a time, guaranteed even when two staff try to borrow it at once.

Dates and times are the library's, in Wrocław's time zone, and the due date is 30 days after the day the book was borrowed.

## User Stories

1. As a member of staff, I want readers to be in the tool already, so that the desk can record borrowings without a registration step this chunk does not build.
2. As a member of staff, I want to see all readers a page at a time, so that the list stays usable as readers are added.
3. As a member of staff, I want to find a reader by the library card number on their card, so that I can get from the card in the reader's hand to their record.
4. As a member of staff, I want spaces around a library card number I search for ignored, so that a careless paste still finds the reader.
5. As a member of staff, I want each reader shown with their card number, name and email, so that I can check I have the right person.
6. As a member of staff, I want to record that a reader borrows a book, so that the tool knows the book is out and with whom.
7. As a member of staff, I want a borrowing refused when the book is already borrowed, so that one book is never out with two readers.
8. As a member of staff, I want that refusal to hold even when a colleague borrows the same book at the same moment, so that a race at two desks cannot put one book with two readers.
9. As a member of staff, I want a borrowing refused when the book or the reader does not exist, so that a mistyped id is caught instead of recorded.
10. As a member of staff, I want any reader to be able to borrow any available book, with no limit on how many books they have and no block for an overdue book, because the library has no such rules.
11. As a member of staff, I want the borrowing recorded at the moment I record it, with no way to give an earlier date, because borrowings and returns happen at the desk and there is no returns box.
12. As a member of staff, I want the due date given back when I record a borrowing, so that I can tell the reader when to bring the book back.
13. As a member of staff, I want the due date to be 30 days after the day the book was borrowed, whatever the time of day, so that two readers borrowing on the same day are due back on the same day.
14. As a member of staff, I want the day of a borrowing to be Wrocław's day, so that a book borrowed just after midnight local time counts as borrowed that day, not the day before.
15. As a member of staff, I want to record that a borrowed book has been returned, so that the tool shows it as available again.
16. As a member of staff, I want a second return of the same borrowing refused, so that a double click does not overwrite when the book came back.
17. As a member of staff, I want a return to reach only the borrowing I meant, so that a stale or repeated request can never end a later borrowing of the same book.
18. As a member of staff, I want to record a return without sending a request body, so that returning a book is a single bare request.
19. As a member of staff, I want each book in the list to show whether it is available or borrowed, so that the list answers the question the tool exists for.
20. As a member of staff, I want looking up one book to show, for a borrowed book, when it was borrowed, when it is due and the reader's card number, name and email, so that I know where the book is.
21. As a member of staff, I want looking up an available book to show that it has no borrowing, so that I can tell at a glance it is on the shelf.
22. As a member of staff, I want the open borrowing's id on the book, so that I can return the book I am holding.
23. As a member of staff, I want deleting a borrowed book to erase its open borrowing with it, as ADR 0005 decided, so that no borrowing is left pointing at a book that is gone.
24. As an API client, I want a recorded borrowing returned with its id, book, reader, times and due date, so that I can show it and later return it.
25. As an API client, I want times given in ISO 8601 with the library's offset, so that I can convert them to any zone.
26. As an API client, I want to be told that the due date is a Wrocław calendar day, so that I do not compare it with my own day and get it wrong around midnight.
27. As an API client, I want each refusal as a validation error with the field's name (the request field's, or the association's for a reference such as `book_id`) and a stable code, so that I can react to it without reading the message.
28. As an API client, I want an unknown borrowing in a return URL to answer 404, so that I can tell a missing borrowing from a refused return.
29. As a reviewer, I want the uniqueness and reference guarantees in the database and the rules in the models, as ADR 0006 records, so that the split is deliberate and written down.
30. As a reviewer, I want the due date computed rather than stored, with the cost of changing the 30-day rule recorded in ADR 0008, so that nobody changes the rule without knowing every borrowing moves with it.
31. As a developer, I want the smoke script to borrow and return a book across a restart with a seeded reader, so that I know borrowings survive a restart and the seeds ran under compose.
32. As a developer, I want the date boundaries pinned by tests with the clock frozen, so that a time zone mistake fails a test instead of a reader's due date.
33. As a maintainer, I want the accepted gaps (a race between two returns, seeds-only readers) written down, so that nobody mistakes them for oversights.

## Implementation Decisions

### Routes

All under `/v1`, following chunk 2's conventions.

| Request | Does | Success |
|---|---|---|
| `GET /v1/readers` | Lists readers, one page at a time | 200, a list response |
| `GET /v1/readers?card_number=000123` | Lists the reader with that exact library card number, if any | 200, a list response with 0 or 1 reader |
| `POST /v1/borrowings` | Records that a reader borrows a book | 201, the borrowing |
| `POST /v1/borrowings/:id/return` | Records the return of that borrowing | 200, the borrowing |

- There is no reader add, show, edit or delete, and no borrowing list or show. Registering readers is a separate feature (`.scratch/reader-registration/`); a book's history is chunk 4.
- A borrowing is found with a plain `find`; an unknown id gets Rails' 404, with the same accepted id-casting gap as books (chunk 2 spec).
- The return is addressed by the borrowing, not the book, for the reason ADR 0005 addresses books by id: a repeated or stale return aimed at borrowing 7 can never end borrowing 9 of the same book. The book's show carries the open borrowing's id.

### Readers

- Columns: id, card number, name, email, timestamps, all `NOT NULL`. Unique indexes on card number and on email.
- **Tidying**: card number, name and email have surrounding whitespace removed; the email is also lowercased. Name keeps its accents, capitals and inner spaces.
- **Card number**: present; exactly six ASCII digits, `000000` included, never padded; unique. The same rules as a book's serial number.
- **Name**: present; at most 255 characters after trimming.
- **Email**: present; matches Ruby's `URI::MailTo::EMAIL_REGEXP`; unique. Lowercasing before saving is what makes `Ann@X.org` and `ann@x.org` the same reader, so the unique index is a plain one. Nothing checks that the mailbox exists.
- JSON: `{"id": 7, "card_number": "000123", "name": "…", "email": "…"}`, rendered by a `ReaderResource`.
- The list is by id, ascending, paged with Pagy's defaults like the book list, as `{"readers": [ … ], "pagination": { … }}` with the same six paging keys.
- `card_number` is an exact-match filter applied before paging, trimmed like a stored card number, otherwise matched as given; a malformed or empty value matches nothing, and a list of values matches any of them. It lives in a `ReadersQuery`, the counterpart of `BooksQuery`.

### Seeds

- Readers get into the tool only through seeds. About ten readers with clearly invented names and emails on `example.org`, a reserved domain, so that a real mailer wired up later can reach nobody.
- Each reader is found or created by card number, so running the seeds twice is safe. Compose runs them when it first prepares an empty database (found in chunk 1).
- No books are seeded; that is chunk 6.

### Borrowings

- Columns: id, book, reader, borrowed at, returned at, timestamps. All `NOT NULL` except returned at, which is empty until the book is returned.
- Foreign keys to books and to readers. A partial unique index on the book, limited to borrowings whose returned at is empty: at most one open borrowing per book (ADR 0006 as amended in this chunk).
- A book has many borrowings, deleted with it when the book is deleted (ADR 0005). Readers are never deleted.
- **Dates and times** (ADR 0008):
  - The application's time zone is `Europe/Warsaw`. Timestamps are stored in UTC.
  - Borrowed at and returned at are set by the tool to the current time; no request field sets them (the 2026-12-09 rule in `docs/library.md`).
  - The due date is not stored. A borrowing works it out in one place: the calendar day of borrowed at in `Europe/Warsaw`, plus 30 days. The 30 days is one named constant beside that computation. If the 30-day rule changes, this is the code to change, and every borrowing's due date moves with it (ADR 0008).
  - Timestamps are rendered explicitly as ISO 8601 strings with seconds and the Warsaw offset, such as `"2026-12-09T14:05:00+01:00"`, in the resource itself rather than left to the JSON encoder. The due date is rendered as `"2027-01-08"`.
- JSON of a borrowing, rendered by a `BorrowingResource`:

```json
{
  "id": 9,
  "book_id": 42,
  "borrowed_at": "2026-12-09T14:05:00+01:00",
  "due_on": "2027-01-08",
  "returned_at": null,
  "reader": {"id": 7, "card_number": "000123", "name": "…", "email": "…"}
}
```

### Borrowing a book

- Body: `{"book_id": 42, "reader_id": 7}`, read with `params.expect(borrowing: [:book_id, :reader_id])` through Rails' JSON parameter wrapping, like books. An empty object gets a 400; unknown fields are dropped.
- A `Books::Borrow` operation creates the borrowing and returns it, saved or with its errors, like `Books::Add`.
- Refusals are 422s in chunk 2's `{"errors": [...]}` format, with Rails' own codes and messages. Errors are reported under the association names `book` and `reader`, as Rails' `belongs_to` validations report them, not the request field names `book_id` and `reader_id`. The open-borrowing refusal is reported under `book` too, so a client sees one name for the field. This is chunk 2's convention as amended in this chunk: `field` is the request field's name, or the association's name for a field that refers to another record.

| Field | Code | Message | When |
|---|---|---|---|
| `book` | `blank` | must exist | Missing, or no book with that id |
| `book` | `taken` | has already been taken | The book has an open borrowing |
| `reader` | `blank` | must exist | Missing, or no reader with that id |

- An unknown book is a 422, not a 404: the id is in the body, not the URL.
- Two simultaneous borrows of one book can both pass the validation; the partial unique index stops the second, and `Books::Borrow` reports that `ActiveRecord::RecordNotUnique` as `book` `taken`. The partial index is the borrowings table's only unique index, so the error is not inspected further.

### Returning a book

- `POST /v1/borrowings/:id/return` takes no body. A `Books::Return` operation sets returned at to the current time and returns the borrowing, saved or with its errors; the controller answers 200 with the borrowing.
- A borrowing already returned is refused with a 422: `{"field": "returned_at", "code": "already_returned", "message": "has already been returned"}`. It is the first code that is not one of Rails' own types; Rails has none for this. The message comes from the application's English locale.
- **Accepted race**: there is no lock. Two returns of one borrowing sent at the same moment can both pass the check and both answer 200, the later time ending up in returned at. Either way the book is returned, which is what both requests asked for, so the race is accepted. A comment in `Books::Return` says so. A return sent after another has finished is still refused.
- After the book is deleted its borrowings are gone, so a return aimed at one gets a 404.

### Books

- `status` is `borrowed` when the book has an open borrowing, otherwise `available`. Still worked out, never stored.
- **The list** shows each book as in chunk 2, `status` included, with no borrowing data. `BooksQuery` preloads each book's open borrowing with the page, so the list does not run one query per book.
- **Show** adds a `borrowing` key: the open borrowing, rendered by `BorrowingResource` like the borrowing a borrow or return answers with, or `null` when the book is available. Its `book_id` and `returned_at` are not needed there (always this book's id, and `null`) and are kept so that a borrowing has one shape everywhere. The open borrowing and its reader are loaded with the book. Chunk 4 adds the history alongside it.

### The JSON body check

- Chunk 2's check, which answers 415 to a `POST`, `PUT` or `PATCH` whose body is not JSON, now applies only to requests that have a body; a body of only whitespace counts as none. A bare `POST …/return` with no body and no `Content-Type` reaches the action. A return sent with a form body still gets 415.
- Side effect: `POST /v1/books` with no body at all now gets 400 (no `book`) instead of 415.

### Smoke script

Extends `bin/smoke`:

- After the first start, add the smoke book as before. Find a seeded reader by card number through `GET /v1/readers?card_number=…`, taking the id from the body as the book's id is taken. Borrow the book (201) and show it, expecting `"status":"borrowed"`.
- After the restart, show the book again and expect it still borrowed. Return the borrowing (200), show the book and expect `"status":"available"`. Then delete it as before.

### Documentation

- `config.time_zone` gets a comment pointing at ADR 0008.
- The README note that dates and times are the library's, in `Europe/Warsaw`, and that `due_on` is a Warsaw date is chunk 6's (recorded under chunk 6 in `.scratch/chunks.md`).

## Testing Decisions

As in chunk 2, a good test checks what a client can observe: status, headers and JSON body of an HTTP response. It does not assert on which classes, gems, queries or callbacks produce them.

- **Request specs** are the main seam, one file per endpoint as for books:
  - Borrow: 201 with the borrowing's full JSON and no `Location` header; 422 with `book` `blank` (missing, unknown), `book` `taken`, `reader` `blank` (missing, unknown); 400 for an empty object; and the shared example group `an endpoint that takes a JSON body`.
  - The borrow race, tested at the HTTP seam as the `Books::Add` race is: the duplicate is made to pass validation so it reaches the partial index, and must answer 422 `book` `taken`.
  - Return: 200 with returned at filled in; 404 for an unknown id; 422 `already_returned` on a second return; a bare `POST` with no body or `Content-Type` is not refused with 415; a form body still is.
  - Readers: the list envelope with all six paging keys, order by id, the `card_number` filter matching one reader, matching none, and trimmed.
  - Books: the list shows `borrowed` for a book with an open borrowing and `available` for one never borrowed or returned; show includes the open borrowing and its reader, or `null`; deleting a borrowed book answers 204 and a return of its borrowing then answers 404.
- **Dates**, in the request specs with the clock frozen:
  - A book borrowed at 23:30 UTC on 31 December is borrowed on 1 January in Warsaw; `borrowed_at` shows `+01:00` and `due_on` is 31 January.
  - A book borrowed just before the end of March, when Warsaw moves to summer time, is due 30 calendar days later, and a return after the change shows `+02:00`.
- **A model spec** covers the Reader's tidying and validations with shoulda-matchers, following the book model spec: every card number rule, name presence and the 255-character limit, the email format, uniqueness and lowercasing.
- **No spec for seeds.** Running them twice is safe by construction (find or create by card number), and the smoke script proves they ran under compose.
- **No unit specs** for `Books::Borrow`, `Books::Return`, the due-date computation or the queries: the request specs reach them all.
- **The smoke script** is the only test of these endpoints in the production image, under compose.

Prior art: `spec/requests/v1/books/*`, the shared JSON-body example group, `spec/models/book_spec.rb`, and the request helpers. Add reader and borrowing factories; the reader factory uses unique, valid card number and email sequences.

## Out of Scope

- Registering, editing or deleting readers, and looking up one reader (`.scratch/reader-registration/`).
- A book's borrowing history (chunk 4). A list of borrowings is a follow-up, `.scratch/borrowing-lists/` (corrected 2026-12-09 in chunk 4).
- Reminder emails (chunk 5).
- Recording a borrowing or a return on an earlier day; borrowing limits and blocks for overdue books.
- A lock on returns; the race is accepted above.
- Storing the due date (ADR 0008), and time zones per reader or client.
- Database check constraints (ADR 0006).
- Seeding books and documenting the endpoints in the README (chunk 6).
- A book deleted between `Books::Borrow`'s validation and its insert reaches the foreign key and answers 500 instead of 422. The window is tiny and the book is gone either way.
- NUL bytes in reader fields behave as in books (chunk 2 spec): Postgres refuses them and the answer is 500. Readers come only from seeds, so no request can send one.

## Further Notes

Decided while grilling this chunk, on 2026-12-09:

- Readers enter the tool through seeds only; staff can list them and find one by card number. Registering readers through the API is a follow-up, `.scratch/reader-registration/issues/01-register-readers.md`.
- ADR 0006 amended: the database also guarantees uniqueness for readers and open borrowings, and references from borrowings. Still no check constraints.
- ADR 0008: the due date is computed from the borrow time, not stored; the library's time zone is `Europe/Warsaw`, and API clients must be told.
- `docs/library.md`: new 2026-12-09 rule that borrowings and returns are recorded on the day they happen, at the desk, with no returns box.
- `GLOSSARY.md`: new terms **Reader**, **Library card number**, **Borrow**, **Return** and **Due date**.
- `.scratch/chunks.md`: "borrowing record" corrected to **Borrowing**; the reader follow-up listed; the README's time zone note added to chunk 6.

No question needed the librarian.
