# Spec: Books

Status: ready-for-agent

Chunk 2 of the library API. See the chunk index in `.scratch/chunks.md`. Decisions recorded as ADRs are cited by number; library rules are in `docs/library.md`; terms are as defined in `GLOSSARY.md`.

## Problem Statement

The stack starts and answers `/up`, but the library cannot record a single book. Staff need to add the books the library owns, see them listed, look one up, and delete one. There is also no API convention yet: no URL scheme, no JSON shape for a book or a list, and no error format. Every later chunk builds on these, so they have to be settled with the first real resource.

## Solution

Staff can add a book with its serial number, title and author, list all books a page at a time, find a book by the serial number on its label, look up one book, and delete a book. Every book shows as available until borrowing exists in chunk 3.

The chunk also sets the conventions the rest of the API follows: versioned routes under `/v1`, resources addressed by id, a list response with paging data in the body, and validation errors as a JSON list with a stable code for each field problem.

## User Stories

1. As a member of staff, I want to add a book with its serial number, title and author, so that the tool knows the library owns it.
2. As a member of staff, I want the tool to refuse a serial number that is not exactly six digits, so that a mistyped label is caught when the book is added.
3. As a member of staff, I want `000000` accepted like any other six digits, so that the tool does not second-guess a label.
4. As a member of staff, I want a serial number that another book already has refused, so that two books never share a label.
5. As a member of staff, I want leading zeros kept exactly as printed, so that `004512` stays `004512` and `4512` is refused rather than padded.
6. As a member of staff, I want spaces around a serial number, title or author removed, so that a careless paste does not create a slightly different entry.
7. As a member of staff, I want an empty title or author refused, so that every book can be identified by more than its number.
8. As a member of staff, I want a title or author over 255 characters refused, not cut short, so that nothing I typed is silently lost.
9. As a member of staff, I want accents and capitals kept as I typed them, so that names appear correctly.
10. As a member of staff, I want to see all books a page at a time, so that the list stays usable with about 45,000 books.
11. As a member of staff, I want each page to tell me which page it is, how many books and pages there are, and which pages come before and after, so that I can step through the list.
12. As a member of staff, I want to find a book by the serial number on its label, so that I can get from the book in my hand to its record.
13. As a member of staff, I want to look up one book, so that I can check its details and status.
14. As a member of staff, I want each book to show whether it is available or borrowed, so that the list answers the question the tool exists for.
15. As a member of staff, I want to delete a book, so that the tool stops listing a book the library no longer has.
16. As a member of staff, I want a delete to reach only the book I meant, even if another book was later added under the same serial number, so that a stale reference never destroys the wrong book.
17. As an API client, I want a newly added book returned with its id, so that I can address it without searching for it.
18. As an API client, I want validation errors listed with a stable code for each field problem, so that I can react to them without parsing message text.
19. As an API client, I want a request whose body is not JSON refused with a 415, so that a missing header in `curl` is not mistaken for missing fields.
20. As an API client, I want an unknown book, an unknown route and a bad request to answer with the right status, so that I can tell the failures apart.
21. As a reviewer, I want the routes versioned under `/v1`, so that the API can change later without breaking its clients.
22. As a developer, I want the smoke script to add, list and delete a real book across a restart, so that I know the database is reachable and data survives a restart.
23. As a developer, I want every endpoint and error status covered by request specs, so that the conventions later chunks copy are pinned down.
24. As a maintainer, I want the deliberate gaps (no database constraints, optional gems, unsorted list) recorded, so that nobody mistakes them for oversights.

## Implementation Decisions

### Routes

All under `/v1`. A book is addressed by its id, not its serial number, so that a delete aimed at a book already gone can never reach a newer book entered under the freed serial number (ADR 0005).

| Request | Does | Success |
|---|---|---|
| `POST /v1/books` | Adds a book | 201, the book |
| `GET /v1/books` | Lists books, one page at a time | 200, a list response |
| `GET /v1/books?serial_number=004512` | Lists the book with that exact serial number, if any | 200, a list response with 0 or 1 book |
| `GET /v1/books/:id` | Shows one book | 200, the book |
| `DELETE /v1/books/:id` | Deletes a book (ADR 0005) | 204, no body |

- The id is the table's ordinary `bigint` primary key, sent as a JSON integer. Postgres never gives an id to a second row, so ids are never reused.
- The book is found with a plain `Book.find`. An id that matches no book, such as `abc`, gets a 404.
- Accepted gap: Rails casts the id, so `1abc` and `01` reach book 1, and the router reads `/v1/books/1.0` as book 1 in format `0`. A mistyped id can therefore show or delete book 1. A strict check was built and then removed as more than this chunk needs.
- Chunk 4 extends show with the book's borrowing history; this chunk's show is the book alone.
- There is no version-less route.

### The book

- Columns: id, serial number, title, author, timestamps, all `NOT NULL`. The serial number has a unique index.
- JSON: `{"id": 42, "serial_number": "004512", "title": "…", "author": "…", "status": "available"}`. No timestamps.
- `status` uses the glossary's words, `available` or `borrowed`. It is worked out from the book's borrowings and never stored. In this chunk, with no borrowings yet, the model answers `available` for every book; chunk 3 changes only that method.
- JSON is rendered with Alba: `BookResource` for a book, `PaginationResource` for a list's paging data, and `ErrorResource` for each validation error in a 422. ADR 0007 records that Alba is a convenience, not a requirement.

### The list

- The list is in the order the books were added: by id, ascending. Sorting is a separate feature, not designed yet (`.scratch/book-list-sorting/`, and the 2026-12-09 rule in `docs/library.md`).
- Paging uses Pagy's offset paginator with its defaults (ADR 0007): 20 books per page, chosen with `?page=N`. The client cannot change the page size. A missing, zero, negative or non-numeric page is read as page 1, and a page past the end is returned empty, not as an error.
- Response: `{"books": [ … ], "pagination": {"page": 1, "limit": 20, "count": 45000, "pages": 2250, "previous": null, "next": 2}}`. `previous` and `next` are page numbers, or `null` when there is none. All six keys are always present. They are rendered by an Alba resource, `PaginationResource`, from the paginator's readers; Pagy's own `data_hash` would leave out keys whose value is nil.
- `serial_number` is an exact-match filter applied before paging. The value is trimmed like a stored serial number, so `?serial_number=%20004512` finds `004512`, and is otherwise matched as given. A malformed or empty value is not an error, it just matches nothing. Given as a list (`?serial_number[]=004512&serial_number[]=004513`), it matches any of the values.
- The filter and the order live in a query object, `BooksQuery`, so the controller only pages and renders.

### Input

- Parameters come through `params.expect(book: [:serial_number, :title, :author])`, relying on Rails' JSON parameter wrapping, so clients send a flat object: `{"serial_number": "004512", "title": "…", "author": "…"}`.
- Unknown fields are dropped silently. A field given as an array or object is filtered out by `expect` and then reported as `blank`.
- The API accepts only JSON bodies. A `POST`, `PUT` or `PATCH` whose `Content-Type` is not `application/json` (a charset parameter is fine) gets a 415 before the action runs, from a `before_action` in the application controller. This covers a form-encoded body sent by `curl -d` without the JSON header.
- When `expect` finds no `book` in a JSON body (an empty object `{}`), the answer is a 400.
- Unparseable JSON gets a 400. In development it gets a 500 instead: Rails' debug page fails while rendering the parse error.

### Validation and tidying

All in the model, with Rails' own validations and `normalizes` (ADR 0006: no check constraints in the database).

- **Tidying**: serial number, title and author have surrounding whitespace removed (Ruby's `strip`), and nothing else. Inner spaces, accents and capitals are kept as typed. Values are not checked for being JSON strings: Rails casts them, so a serial number sent as the number `123456` is accepted as `"123456"`.
- **Serial number**: present; exactly six ASCII digits (Rails' format validation), `000000` included; unique. It is never padded: `"4512"` is refused. It cannot be changed after the book is added; this chunk has no update endpoint, so nothing can change it.
- **Title and author**: present, and at most 255 characters after trimming.
- **Adding**: a `Books::Add` operation saves the book and returns it, saved or with its errors. Two simultaneous adds of one serial number can both pass the uniqueness validation; the unique index stops the second, and `Books::Add` reports that `ActiveRecord::RecordNotUnique` as the validation error `taken`. The serial number is the only unique column, so the error is not inspected further.

Error codes are Rails' own error types, one per failed rule, in the `code` of each `errors` entry, with Rails' default message:

| Code | Message | Meaning |
|---|---|---|
| `blank` | can't be blank | Missing or empty after trimming |
| `invalid` | is invalid | Serial number is not exactly six digits |
| `taken` | has already been taken | Another book has this serial number |
| `too_long` | is too long (maximum is 255 characters) | Title or author over 255 characters |

### Error responses

Only a validation failure has a body of our own: a 422 with each field that broke a rule.

```json
{
  "errors": [
    {"field": "serial_number", "code": "taken", "message": "has already been taken"}
  ]
}
```

- `field` is the request field's name, or for a field that refers to another record (such as `book_id`) the association's name (`book`), as Rails' `belongs_to` validations report it; `code` is Rails' error type; `message` is Rails' message for the rule, without the field name. (Amended 2026-12-09 in chunk 3, which added the first reference fields.)
- There is no `rescue_from` and no custom exceptions app. Create renders its 422 itself from `Books::Add`'s result. The 415 for a body that is not JSON is answered, with no body, by the application controller's `before_action`. Every other error is mapped to its status by Rails and answered by Rails' default exceptions app: 404 for a missing record or an unknown route, 400 for a missing `book` or unparseable JSON, 500 for an unhandled exception in production.
- Every route under `/v1` has JSON as its default format, so responses are JSON whatever the request's `Accept` header says, and Rails' own error responses there come back in JSON, such as `{"status": 404, "error": "Not Found"}`. An unknown route matches no route and so gets no default: its 404 body still depends on `Accept`, empty for plain `curl`.
- One standard shape for every error, such as RFC 9457 problem details, was built and then removed as more than this chunk needs. It is noted as a possible improvement in `docs/improvements-and-concerns.md`.

### Smoke script

Extends `bin/smoke`:

- After the first start, add a book with a fixed serial number and expect 201. Take its id from the response body, so the script needs no JSON tool. Find it in the list with the `serial_number` filter.
- After the restart, find it again with the filter: data survived the restart.
- Delete it through its URL and expect 204, then show it and expect 404.

### Gems

- Add `alba` (4.x) and `pagy` (43.x). Both are recorded as optional conveniences in ADR 0007.

## Testing Decisions

A good test checks what a client can observe: status, headers and JSON body of an HTTP response. It does not assert on which classes, gems or callbacks produce them.

- **Request specs** are the main seam, following chunk 1's `/up` spec. Each endpoint gets its success case and each error status it can return: 201 with no `Location` header, 200 list and show, 204 delete, 404 for an unknown id and for `abc`, 400 for unparseable JSON and for a missing `book`, 415 for a body that is not JSON, 422 with the right `field` and `code`. The body checks that apply to every endpoint taking a body (415 for a form or `text/plain` body, 400 for unparseable JSON, a charset accepted) are a shared example group, `an endpoint that takes a JSON body`, used by create. They also cover the list envelope with all six paging keys on the first, a middle, the last and a past-the-end page, the `serial_number` filter matching one book and matching none, and the order by id.
- **A model spec** covers trimming and the validations with shoulda-matchers: every serial number rule, presence, and the 255-character limit after trimming.
- **The uniqueness race** is tested at the HTTP seam by making the added book pass validation, so the duplicate reaches the unique index as the second of two simultaneous adds would, and checking it answers as a 422 with code `taken`.
- **Error statuses**: the test environment sets `consider_all_requests_local = false`, so request specs get the status production answers with instead of Rails' debug page, which also fails on a request whose JSON does not parse. Of Rails' own error bodies only the show 404 is tested, sent with `Accept: */*`, to pin down that responses under `/v1` are JSON whatever the request accepts. Unhandled exceptions still raise in specs, so there is no 500 test.
- **The smoke script** is the only test of the endpoints in the production image, under compose.

Prior art: `spec/requests/health_spec.rb`. FactoryBot and shoulda-matchers are configured; add a book factory with a unique, valid serial number sequence.

## Out of Scope

- Sorting the list (`.scratch/book-list-sorting/`).
- Search beyond an exact serial number.
- Editing a book; there is no update endpoint.
- Readers, borrowing, returning and a real `borrowed` status (chunk 3).
- A book's borrowing history (chunk 4).
- Database check constraints (ADR 0006).
- Control characters in a title or author are not checked. A NUL byte reaches Postgres, which refuses it, so the add answers 500 instead of 422. Other control characters, such as a bell or an escape, are stored as sent. A check was built and then removed as more than this chunk needs; it belongs in the model's validations if it is wanted.
- A NUL byte inside a serial number, such as `"12\u00003456"`, also answers 500 instead of 422 `invalid`. The format check refuses it, but the uniqueness check still runs and sends the value to Postgres, which refuses it. The serial number filter answers 500 for the same value. A NUL at either end is removed by trimming. Running the uniqueness check only once the format passes would fix both.
- Checking that values arrive as JSON strings, Unicode normalisation (NFC) and collapsing inner spaces, all built and then removed for the same reason.
- Seeds and endpoint documentation in the README (chunk 6).
- One standard shape for every error response (noted as a possible improvement in `docs/improvements-and-concerns.md`).

## Further Notes

Decided while grilling this chunk, on 2026-12-09:

- ADR 0005 updated: books are deleted by id, and the mistyped-id risk replaced the mistyped-serial one.
- ADR 0006: rules are enforced by model validations only, and when to add constraints.
- ADR 0007: Alba and Pagy are conveniences, not requirements.
- `docs/library.md`: the ordering rule was replaced by a 2026-12-09 rule that the list is in the order books were added. The 2026-12-08 rule that titles file exactly as entered stays, for the sorting feature to use.
- `GLOSSARY.md`: new term **Add**.

Facts checked while grilling:

- Pagy 43.8.9 defaults, read from the gem's source: page size 20, page parameter `page`, page size not settable by the client unless `client_limit` is configured, a bad page read as 1, a page past the end returned empty unless `raise_range_error` is set.
- The development and test databases use the ICU `en-US` collation; the compose database uses glibc `en_US.utf8`. This chunk does not sort by text, so it does not matter yet; it is recorded in the sorting issue.

Changes from the design, made while building on 2026-12-09:

- Every book column is `NOT NULL`, approved by the user during the build; ADR 0006 was amended to say the database guarantees `NOT NULL` and the unique index, and nothing else.
- After review the user simplified the build: a plain `Book.find`, a `BooksQuery` object, no `rescue_from`, trimming only, no string check, Rails' format validation, a `Books::Add` operation for the uniqueness race, and no control-character check. The error codes became Rails' own (`invalid` for the format). `000000` is no longer refused.
- RFC 9457 problem details were removed as well (the `ProblemDetails` builder and the custom exceptions app): the 422 is now `{"errors": [...]}`, and other errors use Rails' default responses. Standardising error responses is noted as a possible improvement in `docs/improvements-and-concerns.md`.
- `docs/library.md`: the serial number, tidying and 255-character rules were replaced by 2026-12-09 rules to match.
- The API accepts only JSON bodies: a body that is not JSON now gets a 415, where the design had a 400 from `expect` and no 415. Routes under `/v1` default to JSON, so Rails' error responses there are JSON whatever the `Accept` header says.

No question needed the librarian.
