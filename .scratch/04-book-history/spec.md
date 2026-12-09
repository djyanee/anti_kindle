# Spec: Book detail with history

Status: ready-for-agent

Chunk 4 of the library API. See the chunk index in `.scratch/chunks.md`. Decisions recorded as ADRs are cited by number; library rules are in `docs/library.md`; terms are as defined in `GLOSSARY.md`.

## Problem Statement

Looking up a book shows whether it is available or borrowed and, for a borrowed book, its open borrowing. Nothing shows who had the book before. The brief asks the tool to keep each book's full borrowing history, with the borrow date, the return date and the reader's data, and the tool records every borrowing but gives staff no way to see them.

## Solution

Looking up one book also shows its borrowing history: every borrowing of the book, newest first, the open one included, each with when it was borrowed, when it was due, when it came back and the reader who had it. The open borrowing stays where chunk 3 put it, so a client can still return the book it is holding without searching the history. Showing the history costs the lookup no more queries per borrowing: show runs three queries however long the history is.

## User Stories

1. As a member of staff, I want looking up a book to show every borrowing it has had, so that I can see who had it and when.
2. As a member of staff, I want each borrowing in the history to show when it was borrowed, when it was due and when it was returned, so that I can tell whether it came back late.
3. As a member of staff, I want each borrowing to show the reader's card number, name and email, so that I can contact whoever had the book.
4. As a member of staff, I want the most recent borrowing first, so that "who had it last" is the first thing I read.
5. As a member of staff, I want the open borrowing included in the history, so that the history is the whole story of the book.
6. As a member of staff, I want the open borrowing still shown on its own as well, so that I can return the book without searching the history.
7. As a member of staff, I want a book that has never been borrowed to show an empty history, so that "never borrowed" is visible rather than missing.
8. As a member of staff, I want the whole history in one response, so that I do not page through a single book's past.
9. As an API client, I want each borrowing in the history in the same shape as a borrowing everywhere else, so that one piece of code reads them all.
10. As an API client, I want the book's status, its open borrowing and its history always to agree within one response, so that a return recorded at the same moment cannot give me a contradictory answer.
11. As a reviewer, I want the reason the history is unpaged, and the endpoint to move to if that stops being true, written beside the code, so that nobody mistakes it for an oversight.
12. As a reviewer, I want the order of the history written where it is defined, so that I know it is deliberate.
13. As a reviewer, I want it written down that a past borrowing shows the reader as they are now, so that adding reader editing later does not surprise anyone.
14. As a developer, I want show held to three SQL queries by a test, so that a later change cannot quietly bring back one query per borrowing.
15. As a developer, I want the smoke script to check the history after a restart, so that I know it survives in the production image under compose.

## Implementation Decisions

### The response

`GET /v1/books/:id` keeps every key it has (`id`, `serial_number`, `title`, `author`, `status`, `borrowing`) and adds `borrowing_history`:

```json
{
  "id": 42,
  "serial_number": "004512",
  "title": "Lalka",
  "author": "Prus, Bolesław",
  "status": "borrowed",
  "borrowing": { "id": 9, "book_id": 42, "borrowed_at": "2026-12-09T14:05:00+01:00", "due_on": "2027-01-08", "returned_at": null, "reader": { … } },
  "borrowing_history": [
    { "id": 9, "book_id": 42, "borrowed_at": "2026-12-09T14:05:00+01:00", "due_on": "2027-01-08", "returned_at": null, "reader": { … } },
    { "id": 4, "book_id": 42, "borrowed_at": "2026-10-02T10:12:40+02:00", "due_on": "2026-11-01", "returned_at": "2026-10-28T16:30:05+01:00", "reader": { … } }
  ]
}
```

- `borrowing_history` holds every borrowing of the book, returned and open. It is `[]` for a book never borrowed, never `null`.
- Each entry is rendered by `BorrowingResource`, unchanged from chunk 3: one shape for a borrowing everywhere. `book_id` is always this book's id and is kept for that reason.
- The open borrowing appears twice: as `borrowing` and as the first entry of `borrowing_history`. `borrowing` stays so that a client finds the borrowing to return without searching, and so that chunk 3's response is unchanged.
- **Unpaged.** A copy borrowed every month for twenty years has about 240 borrowings, a small response. If histories ever grow far beyond that, the move is a separate `GET /v1/books/:id/borrowings`, paged like the other lists, with show returning the book and its open borrowing only. A comment on `BookDetailsResource` says so.
- **Reader data is current.** Each entry shows the reader's record as it is now, not a copy taken when the book was borrowed. Readers cannot be edited today, so the two are the same. If reader editing is added (`.scratch/reader-registration/`), an old borrowing will show the reader's new name and email. This is noted on that issue.

### Order

- Newest first: `created_at` descending, then `id` descending. The tie-break makes the order deterministic; two borrowings of one book created in the same microsecond are not expected.
- The order is defined in `BookDetailsQuery`, the history's only reader, with a comment giving the order and its tie-break. `Book` gets no second association for the history: `has_many :borrowings` keeps `dependent: :delete_all` (ADR 0005) and stays unordered, so the delete does not carry an order, and nothing else can load the history lazily and add queries to show.
- `created_at` and `borrowed_at` hold the same moment, since the tool sets both when it records the borrowing and takes no earlier date (the 2026-12-09 rule in `docs/library.md`). `created_at` was chosen.

### Three queries

- Show runs three SQL queries: the book, its borrowings in order, and their readers. Loading the open borrowing separately, as chunk 3 does, would make it five.
- A `BookDetailsQuery`, the counterpart of `BooksQuery`, finds the book and loads its borrowings in order with their readers (`book.borrowings.order(created_at: :desc, id: :desc).includes(:reader)`) when it is created. It is also what the resource renders: it passes the book's own fields (`id`, `serial_number`, `title`, `author`) through to the book, exposes the loaded history as `borrowing_history`, and works out `open_borrowing` from that history: the first entry if its `returned_at` is empty, otherwise `nil`. No association on the book is set or changed, and there is no separate value or presenter class. A comment there says that the query exists to keep show at three queries.
- This is correct because a book's open borrowing is always its newest: a borrowing can be created only once the previous one is returned, which chunk 3's partial unique index guarantees (ADR 0006 as amended). A comment on `BookDetailsQuery#open_borrowing` says so.
- The borrowed rule stays in one place: `Book.status(open_borrowing)`. `Book#status` applies it to the book's `open_borrowing` association, as the list reads it, and `BookDetailsQuery#status` applies it to the open borrowing taken from the history.
- Since `status`, `borrowing` and `borrowing_history` all come from the same loaded rows, one response cannot contradict itself, even when a return is recorded while the book is being read.
- An unknown id still gets Rails' 404 from `find`.
- The controller's show becomes `BookDetailsResource.new(BookDetailsQuery.new(params[:id]))`.

### Resource

- `BookDetailsResource` renders a `BookDetailsQuery` and gains `many :borrowing_history, resource: BorrowingResource`. The attributes it inherits from `BookResource`, `status` included, and `open_borrowing` are read from the query.
- Its comment is rewritten to cover: the open borrowing rendered on its own and again at the top of the history, and why; `book_id` and `returned_at` kept for one shape; the history unpaged, and the separate endpoint to move to.

### The list

- Unchanged. The book list shows no borrowing data and `BooksQuery` still preloads only the open borrowing.

### Smoke script

Extends `bin/smoke`. The return path still comes from the borrow's 201 response.

- After the restart and the return, show must have `"status":"available"`, `"borrowing":null`, and one entry in `borrowing_history` with `returned_at` filled in and the seeded reader's card number.

## Testing Decisions

As in chunks 2 and 3, a good test checks what a client can observe: status, headers and JSON body of an HTTP response. The query-count spec below is the one deliberate exception.

- **Request specs** in `spec/requests/v1/books/show_spec.rb`:
  - The key list of show now includes `borrowing_history`.
  - A book never borrowed: `borrowing` is `null`, `borrowing_history` is `[]`.
  - A borrowed book with two returned borrowings and one open one: all three listed newest first, each in the full borrowing shape with its reader; the first entry is the open one and equals `borrowing`; `status` is `borrowed`.
  - A book whose borrowings are all returned: `status` is `available`, `borrowing` is `null`, and the whole history is present.
  - Borrowings of other books never appear in a book's history.
- **The query-count spec**, the one exception to "no assertions on queries": show for a book with several borrowings, each with a different reader, runs exactly three SQL queries. It counts `sql.active_record` notifications during the request, leaving out schema and cached queries. A comment says why it breaks the rule: three queries is a requirement of this chunk, and only a count can catch a change that brings back one query per borrowing.
- **No unit specs** for `BookDetailsQuery`: the request specs reach it.
- **The smoke script** checks the history in the production image, under compose.

Prior art: `spec/requests/v1/books/show_spec.rb`, the borrowing and reader factories (the borrowing factory's `:returned` trait).

## Out of Scope

- Paging the history. A separate, paged `GET /v1/books/:id/borrowings` is the move if histories grow large (see The response).
- A list of all borrowings and a reader's own history: `.scratch/borrowing-lists/issues/01-list-borrowings.md`.
- An `overdue` flag. `due_on` is shown; deciding "overdue as of which day" is left to whoever needs it, possibly chunk 5.
- A copy of the reader's data taken at the time of borrowing. The history shows the reader's current record.
- Borrowing data in the book list.
- The README example for show (chunk 6).

## Further Notes

Decided while grilling this chunk, on 2026-12-09:

- The history goes in show, unpaged, under `borrowing_history`, with the open borrowing included. `borrowing` is kept. Dropping it, so that a client would read `status` to know whether the first entry is current, was considered and rejected.
- The order is `created_at` descending, tied by `id` descending.
- Show stays at three queries; the open borrowing is taken from the loaded history rather than queried separately, and a test pins the count.
- `.scratch/reader-registration/issues/01-register-readers.md`: noted that editing a reader changes how they appear in every book's history.
- `.scratch/borrowing-lists/issues/01-list-borrowings.md`: new follow-up for a list of all borrowings and a reader's history, listed in `.scratch/chunks.md`.
- `.scratch/03-borrow-and-return/spec.md`: its out-of-scope line no longer promises a list of borrowings in chunk 4.

No ADR, no new glossary term and no new library rule. No question needed the librarian.

Changes from the design, made while building on 2026-12-09:

- The order moved from a `borrowing_history` association on `Book` into `BookDetailsQuery`, its only caller. `Book` keeps one association over its borrowings.
- Show no longer sets association targets (`book.association(:open_borrowing).target = …`). `BookDetailsQuery` holds the book and its ordered history, works out the open borrowing itself, and is rendered directly; the borrowed rule became `Book.status(open_borrowing)` so that both `Book` and the query apply it. A separate value class and a presenter were both tried and dropped in favour of the query alone. The response is unchanged.
