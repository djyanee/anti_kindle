# Library API

An API that library staff use to track and update the status of the books the library owns. Staff add, list, look up and delete books, record that a reader borrows a book and that it came back, and see each book's whole borrowing history. Readers get an email reminder 3 days before a book is due and on the day it is due; no real email is sent, each reminder is written to a file. It is a Rails API on PostgreSQL, started with `docker compose up`, with seeded books and readers to try it on. There is no authentication: the brief asks for none.

## Run it

You need Docker. From a fresh clone:

```sh
docker compose up
```

The first start builds the image, which takes a few minutes; later starts take seconds. The API is then at <http://localhost:3000>. No setup comes first: the stack creates its own database, loads the seed data and generates its own secrets the first time it starts.

```sh
curl -i http://localhost:3000/up
```

- **Another port.** If port 3000 is taken, choose another: `API_PORT=3001 docker compose up`.
- **Stop.** `Ctrl-C`, or `docker compose down`. Your data is kept for the next start.
- **Reset.** `docker compose down -v` removes the data and the generated secrets together. The next start begins from nothing.
- **After changing the code.** `docker compose up --build`.

This setup is for local use only. The API is published on localhost over plain HTTP, and the database is not published at all.

## Try it

A walk through every function on the seeded data, in a few minutes. Every response below is one the API really gave, on a stack started from nothing with the repo's files alone. They are shown formatted with [`jq`](https://jqlang.org/); the API sends them compact, so add `| jq` to a command to see them as here. Long responses are shortened with `…`. Ids come from earlier responses: yours may differ, so use the ones your responses show.

**1. Find a reader** by the library card number on their card:

```sh
curl -s 'http://localhost:3000/v1/readers?card_number=000102'
```

```json
{
  "readers": [
    {
      "id": 2,
      "card_number": "000102",
      "name": "Testowy, Jan",
      "email": "jan.testowy@example.org"
    }
  ],
  "pagination": {
    "page": 1,
    "limit": 20,
    "count": 1,
    "pages": 1,
    "previous": null,
    "next": null
  }
}
```

Jan's id is 2.

**2. List the books**, 20 to a page, in the order they were added:

```sh
curl -s http://localhost:3000/v1/books
```

```json
{
  "books": [
    {
      "id": 1,
      "serial_number": "000000",
      "title": "Pan Tadeusz",
      "author": "Mickiewicz, Adam",
      "status": "available"
    },
    {
      "id": 2,
      "serial_number": "004512",
      "title": "Lalka",
      "author": "Prus, Bolesław",
      "status": "available"
    },
    {
      "id": 3,
      "serial_number": "004513",
      "title": "Lalka",
      "author": "Prus, Bolesław",
      "status": "borrowed"
    },
    …
  ],
  "pagination": {
    "page": 1,
    "limit": 20,
    "count": 21,
    "pages": 2,
    "previous": null,
    "next": 2
  }
}
```

**3. Find a book** by the serial number on its label:

```sh
curl -s 'http://localhost:3000/v1/books?serial_number=004514'
```

```json
{
  "books": [
    {
      "id": 4,
      "serial_number": "004514",
      "title": "Lalka",
      "author": "Prus, Bolesław",
      "status": "available"
    }
  ],
  "pagination": {
    "page": 1,
    "limit": 20,
    "count": 1,
    "pages": 1,
    "previous": null,
    "next": null
  }
}
```

**4. Borrow it** for Jan. The answer is `201 Created`, with the due date to give him:

```sh
curl -s -X POST http://localhost:3000/v1/borrowings -H 'Content-Type: application/json' -d '{"book_id": 4, "reader_id": 2}'
```

```json
{
  "id": 23,
  "book_id": 4,
  "borrowed_at": "2026-12-09T18:04:45+01:00",
  "due_on": "2027-01-08",
  "returned_at": null,
  "reader": {
    "id": 2,
    "card_number": "000102",
    "name": "Testowy, Jan",
    "email": "jan.testowy@example.org"
  }
}
```

**5. Show the book.** It is borrowed, and its open borrowing is on it, with the id to return it by:

```sh
curl -s http://localhost:3000/v1/books/4
```

```json
{
  "id": 4,
  "serial_number": "004514",
  "title": "Lalka",
  "author": "Prus, Bolesław",
  "status": "borrowed",
  "borrowing": {
    "id": 23,
    "book_id": 4,
    "borrowed_at": "2026-12-09T18:04:45+01:00",
    "due_on": "2027-01-08",
    "returned_at": null,
    "reader": {
      "id": 2,
      "card_number": "000102",
      "name": "Testowy, Jan",
      "email": "jan.testowy@example.org"
    }
  },
  "borrowing_history": [
    {
      "id": 23,
      …
    }
  ]
}
```

**6. Return it.** A bare request, with no body:

```sh
curl -s -X POST http://localhost:3000/v1/borrowings/23/return
```

```json
{
  "id": 23,
  "book_id": 4,
  "borrowed_at": "2026-12-09T18:04:45+01:00",
  "due_on": "2027-01-08",
  "returned_at": "2026-12-09T18:04:45+01:00",
  "reader": {
    "id": 2,
    "card_number": "000102",
    "name": "Testowy, Jan",
    "email": "jan.testowy@example.org"
  }
}
```

**7. See its history.** The book is available again, and the borrowing is in its history:

```sh
curl -s http://localhost:3000/v1/books/4
```

```json
{
  "id": 4,
  "serial_number": "004514",
  "title": "Lalka",
  "author": "Prus, Bolesław",
  "status": "available",
  "borrowing": null,
  "borrowing_history": [
    {
      "id": 23,
      "book_id": 4,
      "borrowed_at": "2026-12-09T18:04:45+01:00",
      "due_on": "2027-01-08",
      "returned_at": "2026-12-09T18:04:45+01:00",
      "reader": {
        "id": 2,
        "card_number": "000102",
        "name": "Testowy, Jan",
        "email": "jan.testowy@example.org"
      }
    }
  ]
}
```

**8. Delete it.** The answer is `204 No Content`, and the book and its history are gone:

```sh
curl -s -X DELETE http://localhost:3000/v1/books/4
curl -s http://localhost:3000/v1/books/4
```

```json
{
  "status": 404,
  "error": "Not Found"
}
```

**9. See a reminder.** Run today's sweeps by hand and read what they wrote: see [Seeing a reminder now](#seeing-a-reminder-now).

## API

| Request | Does | Success |
|---|---|---|
| [`POST /v1/books`](#post-v1books) | Adds a book | 201, the book |
| [`GET /v1/books`](#get-v1books) | Lists books, a page at a time; `?serial_number=` finds one, `?page=` picks a page | 200, a list |
| [`GET /v1/books/:id`](#get-v1booksid) | Shows a book with its open borrowing and its whole borrowing history | 200, the book |
| [`DELETE /v1/books/:id`](#delete-v1booksid) | Deletes a book and its borrowing history | 204, no body |
| [`GET /v1/readers`](#get-v1readers) | Lists readers, a page at a time; `?card_number=` finds one | 200, a list |
| [`POST /v1/borrowings`](#post-v1borrowings) | Records that a reader borrows a book | 201, the borrowing |
| [`POST /v1/borrowings/:id/return`](#post-v1borrowingsidreturn) | Records the return of that borrowing | 200, the borrowing |
| [`GET /up`](#get-up) | Says the app has booted | 200 |

There is no OpenAPI file and no Swagger UI: this section is the documentation.

### Conventions

- **Routes** are under `/v1`. Responses under `/v1` are always JSON, whatever the request's `Accept` header says.
- **Request bodies** are JSON only: a `POST` whose body is not JSON, such as a form sent by `curl -d` without the header, gets `415 Unsupported Media Type`. Send `Content-Type: application/json`. A body with no fields (`{}`) or one that does not parse gets `400 Bad Request`. A return needs no body at all. Unknown fields are ignored.
- **Ids.** Books and borrowings are addressed by their id, a number the API gives when it creates them and never gives again, so a request aimed at something already deleted can never reach something newer. Serial numbers and card numbers are found through the lists' filters.
- **Lists** are `{"<items>": [...], "pagination": {...}}`, 20 to a page, in the order the items were added. The client cannot change the page size. `pagination` always has six keys: `page`, `limit`, `count` (all items), `pages`, and `previous` and `next`, which are page numbers or `null`. A missing, zero, negative or non-numeric `?page=` is read as page 1, and a page past the end is empty, not an error. A filter (`?serial_number=`, `?card_number=`) matches the exact six digits, ignoring surrounding spaces; a value no item has finds nothing.
- **Validation errors** answer `422 Unprocessable Content` with every field that broke a rule:

  ```json
  {"errors": [{"field": "serial_number", "code": "taken", "message": "has already been taken"}]}
  ```

  `field` is the request field, or for a reference such as `book_id` the thing it refers to (`book`). `code` is stable, for a client to act on; `message` is for people.

  | Code | Meaning |
  |---|---|
  | `blank` | Missing, empty once surrounding spaces are removed, or (for `book` and `reader`) no such record |
  | `invalid` | Not exactly six digits |
  | `taken` | Another book has this serial number, or the book is already borrowed |
  | `too_long` | Over 255 characters |
  | `already_returned` | The borrowing was returned before |

- **Other errors** are answered by Rails, with the status and a short body: `{"status": 404, "error": "Not Found"}` for an id that matches nothing. An unknown route gets a 404 whose body depends on the request's `Accept` header, empty for plain `curl`.

### Dates and times

Dates and times are the library's, in `Europe/Warsaw` (the library is in Wrocław), whatever the zone of the server or the client.

- `borrowed_at` and `returned_at` are timestamps with seconds and their offset: `+01:00` in winter and `+02:00` in summer, such as `"2026-12-09T18:04:45+01:00"`. A client can convert them to any zone.
- `due_on` is a Warsaw calendar day, such as `"2027-01-08"`: 30 days after the day the book was borrowed, whatever the time of day. Nothing in it says it is Warsaw's. A client in another zone that compares it with its own today can be a day out around midnight. See [ADR 0008](docs/adr/0008-the-due-date-is-computed-not-stored.md).
- Borrowings and returns are recorded at the moment the request arrives. No request can give an earlier time.

### `POST /v1/books`

Adds a book: a six-digit serial number, kept as printed with its leading zeros, and a title and an author of up to 255 characters. Surrounding spaces are removed.

```sh
curl -s -X POST http://localhost:3000/v1/books -H 'Content-Type: application/json' -d '{"serial_number": "020001", "title": "Ogniem i mieczem", "author": "Sienkiewicz, Henryk"}'
```

`201 Created`:

```json
{
  "id": 22,
  "serial_number": "020001",
  "title": "Ogniem i mieczem",
  "author": "Sienkiewicz, Henryk",
  "status": "available"
}
```

A serial number that is not six digits (it is never padded) and a title of only spaces:

```sh
curl -s -X POST http://localhost:3000/v1/books -H 'Content-Type: application/json' -d '{"serial_number": "4512", "title": " ", "author": "Prus, Bolesław"}'
```

`422 Unprocessable Content`:

```json
{
  "errors": [
    {
      "field": "serial_number",
      "code": "invalid",
      "message": "is invalid"
    },
    {
      "field": "title",
      "code": "blank",
      "message": "can't be blank"
    }
  ]
}
```

A serial number another book has:

```sh
curl -s -X POST http://localhost:3000/v1/books -H 'Content-Type: application/json' -d '{"serial_number": "004512", "title": "Lalka", "author": "Prus, Bolesław"}'
```

`422 Unprocessable Content`:

```json
{
  "errors": [
    {
      "field": "serial_number",
      "code": "taken",
      "message": "has already been taken"
    }
  ]
}
```

A form body instead of JSON gets `415 Unsupported Media Type`, with no body:

```sh
curl -s -X POST http://localhost:3000/v1/books -d 'serial_number=020002'
```

An empty object gets `400 Bad Request`:

```sh
curl -s -X POST http://localhost:3000/v1/books -H 'Content-Type: application/json' -d '{}'
```

```json
{
  "status": 400,
  "error": "Bad Request"
}
```

| Status | When |
|---|---|
| 201 | Added |
| 422 | `serial_number`: `blank`, `invalid`, `taken`; `title`, `author`: `blank`, `too_long` |
| 400 | No fields (`{}`), or the body does not parse |
| 415 | The body is not JSON |

### `GET /v1/books`

Lists the books, 20 to a page, each with its `status`: `available` or `borrowed`. `?page=` picks a page:

```sh
curl -s 'http://localhost:3000/v1/books?page=2'
```

```json
{
  "books": [
    {
      "id": 22,
      "serial_number": "020001",
      "title": "Ogniem i mieczem",
      "author": "Sienkiewicz, Henryk",
      "status": "available"
    }
  ],
  "pagination": {
    "page": 2,
    "limit": 20,
    "count": 21,
    "pages": 2,
    "previous": 1,
    "next": null
  }
}
```

`?serial_number=` finds the book with that exact serial number, as in [Try it](#try-it), step 3:

```sh
curl -s 'http://localhost:3000/v1/books?serial_number=004512'
```

```json
{
  "books": [
    {
      "id": 2,
      "serial_number": "004512",
      "title": "Lalka",
      "author": "Prus, Bolesław",
      "status": "available"
    }
  ],
  "pagination": {
    …
  }
}
```

It always answers 200: a page past the end or a serial number no book has gives an empty list.

### `GET /v1/books/:id`

Shows one book. `borrowing` is its open borrowing, or `null` when it is available. `borrowing_history` is every borrowing of the book, newest first, the open one included, each with the reader as their record is now; it is `[]` for a book never borrowed, and it is not paged. Seeded book `004512` has been borrowed three times:

```sh
curl -s http://localhost:3000/v1/books/2
```

```json
{
  "id": 2,
  "serial_number": "004512",
  "title": "Lalka",
  "author": "Prus, Bolesław",
  "status": "available",
  "borrowing": null,
  "borrowing_history": [
    {
      "id": 3,
      "book_id": 2,
      "borrowed_at": "2026-10-30T10:00:00+01:00",
      "due_on": "2026-11-29",
      "returned_at": "2026-11-27T09:05:00+01:00",
      "reader": {
        "id": 1,
        "card_number": "000101",
        "name": "Przykładowa, Anna",
        "email": "anna.przykladowa@example.org"
      }
    },
    {
      "id": 2,
      "book_id": 2,
      "borrowed_at": "2026-09-20T10:00:00+02:00",
      "due_on": "2026-10-20",
      "returned_at": "2026-10-20T12:15:00+02:00",
      "reader": {
        "id": 10,
        "card_number": "000110",
        "name": "Roboczy, Paweł",
        "email": "pawel.roboczy@example.org"
      }
    },
    {
      "id": 1,
      "book_id": 2,
      "borrowed_at": "2026-08-11T10:00:00+02:00",
      "due_on": "2026-09-10",
      "returned_at": "2026-09-05T16:30:00+02:00",
      "reader": {
        …
      }
    }
  ]
}
```

A borrowed book is in [Try it](#try-it), step 5.

| Status | When |
|---|---|
| 200 | Found |
| 404 | No book has that id: `{"status": 404, "error": "Not Found"}` |

### `DELETE /v1/books/:id`

Deletes a book together with its whole borrowing history, even while it is borrowed; its serial number can then be added again. Nothing of it is kept ([ADR 0005](docs/adr/0005-deleting-a-book-erases-its-borrowing-history.md)).

```sh
curl -s -X DELETE http://localhost:3000/v1/books/22
```

`204 No Content`, with no body. The same request again:

```json
{
  "status": 404,
  "error": "Not Found"
}
```

| Status | When |
|---|---|
| 204 | Deleted |
| 404 | No book has that id |

### `GET /v1/readers`

Lists the readers, 20 to a page. Readers come only from the seed data; there is no endpoint to add one.

```sh
curl -s http://localhost:3000/v1/readers
```

```json
{
  "readers": [
    {
      "id": 1,
      "card_number": "000101",
      "name": "Przykładowa, Anna",
      "email": "anna.przykladowa@example.org"
    },
    {
      "id": 2,
      "card_number": "000102",
      "name": "Testowy, Jan",
      "email": "jan.testowy@example.org"
    },
    …
  ],
  "pagination": {
    "page": 1,
    "limit": 20,
    "count": 10,
    "pages": 1,
    "previous": null,
    "next": null
  }
}
```

`?card_number=` finds the reader with that exact library card number:

```sh
curl -s 'http://localhost:3000/v1/readers?card_number=000106'
```

```json
{
  "readers": [
    {
      "id": 6,
      "card_number": "000106",
      "name": "Próbny, Tomasz",
      "email": "tomasz.probny@example.org"
    }
  ],
  "pagination": {
    …
  }
}
```

It always answers 200.

### `POST /v1/borrowings`

Records that a reader borrows an available book, now. Any reader can borrow any available book; there is no limit and no block for an overdue book.

```sh
curl -s -X POST http://localhost:3000/v1/borrowings -H 'Content-Type: application/json' -d '{"book_id": 22, "reader_id": 1}'
```

`201 Created`:

```json
{
  "id": 24,
  "book_id": 22,
  "borrowed_at": "2026-12-09T18:04:45+01:00",
  "due_on": "2027-01-08",
  "returned_at": null,
  "reader": {
    "id": 1,
    "card_number": "000101",
    "name": "Przykładowa, Anna",
    "email": "anna.przykladowa@example.org"
  }
}
```

Book 3 (`004513`) is already borrowed, and no reader has id 999999:

```sh
curl -s -X POST http://localhost:3000/v1/borrowings -H 'Content-Type: application/json' -d '{"book_id": 3, "reader_id": 999999}'
```

`422 Unprocessable Content`:

```json
{
  "errors": [
    {
      "field": "reader",
      "code": "blank",
      "message": "must exist"
    },
    {
      "field": "book",
      "code": "taken",
      "message": "has already been taken"
    }
  ]
}
```

| Status | When |
|---|---|
| 201 | Borrowed |
| 422 | `book`: `blank` (missing, or no such book), `taken` (already borrowed); `reader`: `blank` (missing, or no such reader) |
| 400 | No fields (`{}`), or the body does not parse |
| 415 | The body is not JSON |

A book is out with one reader at a time, even when two desks borrow it at the same moment: the second gets the 422 `taken`.

### `POST /v1/borrowings/:id/return`

Records that the book of that borrowing came back, now. It takes no body. The return is addressed by the borrowing, not the book, so a repeated or stale request can never end a later borrowing of the same book; the book's `borrowing` gives the id.

```sh
curl -s -X POST http://localhost:3000/v1/borrowings/24/return
```

`200 OK`:

```json
{
  "id": 24,
  "book_id": 22,
  "borrowed_at": "2026-12-09T18:04:45+01:00",
  "due_on": "2027-01-08",
  "returned_at": "2026-12-09T18:04:46+01:00",
  "reader": {
    …
  }
}
```

The same request again:

```json
{
  "errors": [
    {
      "field": "returned_at",
      "code": "already_returned",
      "message": "has already been returned"
    }
  ]
}
```

| Status | When |
|---|---|
| 200 | Returned |
| 422 | `returned_at`: `already_returned` |
| 404 | No borrowing has that id, or its book was deleted |
| 415 | A body was sent that is not JSON |

### `GET /up`

Answers 200 once the app has booted, and 500 if it failed to. It does not query the database ([ADR 0003](docs/adr/0003-health-check-does-not-query-the-database.md)). The compose healthcheck uses it.

```sh
curl -s http://localhost:3000/up
```

```html
<!DOCTYPE html><html><body style="background-color: green"></body></html>
```

## Seed data

The stack loads seed data the first time it starts: 21 books and 10 readers, with invented names and emails on `example.org`, so a real mailer could reach nobody. The books' borrowings are dated from the day the seeds ran, so that every reminder case falls on that day.

**Reminders on the day the seeds ran:**

| Reader | Card | Reminder | Why |
|---|---|---|---|
| Testowy, Jan | `000102` | Due-soon | *Quo vadis* is due in 3 days |
| Zmyślona, Maria | `000103` | Due-soon, for two books | *Chłopi* and *Ferdydurke*, borrowed the same day, are due in 3 days |
| Fikcyjny, Piotr | `000104` | Due-day | *Solaris* is due today |
| Wymyślona, Zofia | `000105` | Due-day, for two books | *Bogurodzica* and *The Painted Bird* are due today |
| Próbny, Tomasz | `000106` | Both, one for each book | *Przedwiośnie* is due today, *Ziemia obiecana* in 3 days |
| Pokazowa, Ewa | `000107` | Due-soon | *Dziady*, borrowed at 00:30 Wrocław time, which is still the day before in UTC, is due in 3 days by Wrocław's day |
| Wzorcowy, Marek | `000108` | None | Five books out: overdue by 10 days and by 1 (the library sends no overdue notices), and due in 1, 2 and 4 days |
| Umowna, Katarzyna | `000109` | None | Returned yesterday the books that were due today and in 3 days |
| Roboczy, Paweł | `000110` | None | `004513` is due in 10 days |
| Przykładowa, Anna | `000101` | None | Nothing out; she is in `004512`'s and `010017`'s histories |

**Catalogue cases:**

| Serial number | Book | Case |
|---|---|---|
| `000000` | *Pan Tadeusz* | The all-zero serial number, accepted like any other; never borrowed |
| `004512`, `004513`, `004514` | *Lalka* | Three copies of one title: `004512` borrowed three times by two readers and back on the shelf, `004513` borrowed now after an earlier borrowing, `004514` never borrowed |
| `010005` | *Bogurodzica* | No personal author: entered as "Anonymous" |
| `010006` | *The Painted Bird* | A title with "The", kept as entered |
| `010017` | *Słownik języka polskiego* | An organisation as author, "Polska Akademia Nauk"; borrowed once and returned |

**Coming back on another day.** The borrowings keep the dates of the day the seeds ran, so a day later the reminder cases no longer fall on today. Redate them:

```sh
docker compose exec web bin/rails db:seed
```

It prints nothing. It erases every borrowing of a seeded book, including those you made through the API, and records the seeded ones again, dated from today. A seeded book you deleted comes back, under a new id. Books you added and the readers are kept.

`db/seeds.rb` has the details.

## Reminders and operations

### When they are sent

Two sweeps run at 08:00 every day, Wrocław time, inside the `web` container: one sends each reader a due-soon reminder for their books due in 3 days, the other a due-day reminder for their books due that day. One reminder lists all of a reader's books due on its day. Nothing is sent: each reminder is appended to `tmp/mails/<reader's address>` in the container. See [ADR 0009](docs/adr/0009-reminders-are-sent-by-a-daily-sweep.md) and [ADR 0010](docs/adr/0010-sent-reminders-are-not-recorded.md).

### Seeing a reminder now

Run today's two sweeps by hand. The runner prints the jobs' log, shortened here:

```sh
docker compose exec web bin/rails runner 'SendDueSoonRemindersJob.perform_now; SendDueDayRemindersJob.perform_now'
```

```text
[ActiveJob] [SendDueSoonRemindersJob] [67682ed4-…] Performing SendDueSoonRemindersJob (Job ID: 67682ed4-…) from SolidQueue(default)
[ActiveJob] [SendDueSoonRemindersJob] [67682ed4-…] Enqueued ActionMailer::MailDeliveryJob (Job ID: f0693986-…) to SolidQueue(default) with arguments: "ReminderMailer", "due_soon", "deliver_now", {params: {reader: #<GlobalID:… @uri=#<URI::GID gid://anti-kindle/Reader/2>>, due_on: Sat, 12 Dec 2026}, args: []}
…
[ActiveJob] [SendDueDayRemindersJob] [0105ce1d-…] Performed SendDueDayRemindersJob (Job ID: 0105ce1d-…) from SolidQueue(default) in 22.47ms
```

The sweeps queue one email job per reminder, and the worker in the container writes them a moment later. Then list the reminders and read one:

```sh
docker compose exec web ls tmp/mails
```

```text
ewa.pokazowa@example.org
jan.testowy@example.org
maria.zmyslona@example.org
piotr.fikcyjny@example.org
tomasz.probny@example.org
zofia.wymyslona@example.org
```

```sh
docker compose exec web cat tmp/mails/tomasz.probny@example.org
```

```text
Date: Wed, 09 Dec 2026 17:04:47 +0000
From: library@example.org
To: =?UTF-8?B?UHLDs2JueSwgVG9tYXN6?= <tomasz.probny@example.org>
Message-ID: <6b198a2f82ab2_2c1500808b@364d9b9eb2eb.mail>
Subject: Your library book is due back on Saturday, 12 December 2026
MIME-Version: 1.0
Content-Type: text/plain;
 charset=UTF-8
Content-Transfer-Encoding: quoted-printable

Dear Pr=C3=B3bny, Tomasz,

The book you borrowed is due back on Saturday, 12 December 2026:

- Ziemia obiecana, by Reymont, W=C5=82adys=C5=82aw (serial number 010008)=


Please bring it back to the library by then.


Date: Wed, 09 Dec 2026 17:04:47 +0000
From: library@example.org
To: =?UTF-8?B?UHLDs2JueSwgVG9tYXN6?= <tomasz.probny@example.org>
Message-ID: <6b198a2f9d362_2c14f0813cd@364d9b9eb2eb.mail>
Subject: Your library book is due back today
MIME-Version: 1.0
Content-Type: text/plain;
 charset=UTF-8
Content-Transfer-Encoding: quoted-printable

Dear Pr=C3=B3bny, Tomasz,

The book you borrowed is due back today:

- Przedwio=C5=9Bnie, by =C5=BBeromski, Stefan (serial number 010007)

Please bring it back to the library today.
```

Each file holds the whole messages as a mail server would get them, encoded as quoted-printable: Polish letters show as codes such as `=C3=B3` (ó), and a line ending in `=` continues on the next.

- **A repeat.** If the stack was running at 08:00 today, the 08:00 sweeps have already sent these reminders, and running them again sends them a second time (ADR 0010).
- **Gone with the container.** The files are not on a volume: `docker compose down` removes the container and the reminders with it. Until a reminder is written again, `ls tmp/mails` answers that there is no such file or directory.

### Finding missed days

A sweep that should have run while the stack was down is skipped, not caught up, and that day's reminders are not sent. Nothing in the stack shows which days were swept: Solid Queue's record of each run is deleted with its finished job after a day. Work from the outage window instead. Every day whose 08:00 Wrocław time fell while the stack was down was missed, today included if the stack came back after 08:00.

### Which missed days to sweep

For each missed day *d*:

- run the **due-soon** sweep for *d* only if *d* + 3 is still after today;
- run the **due-day** sweep for *d* only if *d* is today.

Skip the rest. Their books are due today, which today's due-day sweep covers, or already overdue, and the library sends no overdue notices. A due-day reminder always says the books are due "today", so one sent on a later day would be false.

For example, the stack was down from Monday 10:00 until Wednesday 12:00, so Tuesday's and Wednesday's 08:00 sweeps were missed. On Wednesday, run Tuesday's due-soon sweep (its books are due Friday), and Wednesday's due-soon and due-day sweeps. Skip Tuesday's due-day sweep: those books were due Tuesday.

### Sweeping a day

Give the sweep the day, as a date in Wrocław. For a missed Tuesday, 8 December 2026, swept on Wednesday:

```sh
docker compose exec web bin/rails runner 'SendDueSoonRemindersJob.perform_now(Date.new(2026, 12, 8))'
```

```text
[ActiveJob] [SendDueSoonRemindersJob] [5be03824-…] Performing SendDueSoonRemindersJob (Job ID: 5be03824-…) from SolidQueue(default) with arguments: Tue, 08 Dec 2026
[ActiveJob] [SendDueSoonRemindersJob] [5be03824-…] Enqueued ActionMailer::MailDeliveryJob (Job ID: f3980feb-…) to SolidQueue(default) with arguments: "ReminderMailer", "due_soon", "deliver_now", {params: {reader: #<GlobalID:… @uri=#<URI::GID gid://anti-kindle/Reader/8>>, due_on: Fri, 11 Dec 2026}, args: []}
[ActiveJob] [SendDueSoonRemindersJob] [5be03824-…] Performed SendDueSoonRemindersJob (Job ID: 5be03824-…) from SolidQueue(default) in 71.28ms
```

Marek's book due Friday gets the due-soon reminder it missed on Tuesday:

```sh
docker compose exec web cat tmp/mails/marek.wzorcowy@example.org
```

```text
…
Subject: Your library book is due back on Friday, 11 December 2026
…
Dear Wzorcowy, Marek,

The book you borrowed is due back on Friday, 11 December 2026:

- Balladyna, by S=C5=82owacki, Juliusz (serial number 010013)

Please bring it back to the library by then.
```

The due-day sweep is `SendDueDayRemindersJob.perform_now(Date.new(…))` in the same way; with no day, each sweep sweeps today. The runner can exit at once and lose nothing: the email jobs are in Solid Queue, and the worker sends them. Books returned since the missed day are left out. A reader already reminded for that day is reminded again (ADR 0010).

## Development

Compose is the delivery artifact only: it runs the production image, with no source mounted and no reloading. Develop and test on your own machine instead:

- **Ruby 4.0.10** (the version in `.ruby-version`) and **PostgreSQL 18**, reached on its local socket as your operating-system user, with no password.
- **`bin/setup`** installs the gems, prepares the development and test databases (the development one with the seed data, the test one without), and starts the server on <http://localhost:3000>. `bin/setup --skip-server` stops before the server.
- **`bin/rspec`** runs the specs.
- **`bin/ci`** runs every check, in order: setup, RuboCop, RSpec, bundler-audit and Brakeman. `CI_STEPS` picks groups of them: `CI_STEPS=checks bin/ci` runs the style and security checks, which need no database, and `CI_STEPS=tests bin/ci` runs setup and the specs. A group it does not know stops it before any check runs.
- **`bin/smoke`** needs Docker. It builds the image from your working tree, uncommitted changes included, starts the stack from nothing, drives it through a borrowing, a reminder sweep and a restart, and removes it. It runs under its own project name and port (3999, or `SMOKE_PORT`), so your own stack and its data are untouched.
- **Reminders in development** are written to `tmp/mails/` on your machine, and nothing is scheduled. Start a sweep from `bin/rails console`, not `bin/rails runner`, which can exit before the emails are written. For a book borrowed today, `SendDueSoonRemindersJob.perform_now(Date.current + 27)` writes its due-soon reminder.

The CI workflow, `.github/workflows/ci.yml`, has three jobs, run in parallel on every push to `main` and every pull request: `checks` runs `bin/ci` with `CI_STEPS=checks`; `tests` runs `bin/ci` with `CI_STEPS=tests` in the test environment, against a Postgres 18 service; `smoke` runs `bin/smoke`. The repo has no remote yet, so the workflow has not run on GitHub; its commands have been run on a developer's machine.

## Design records

- [`GLOSSARY.md`](GLOSSARY.md): the words the code and these documents use, such as *book*, *reader*, *borrowing* and *due-soon reminder*.
- [`docs/library.md`](docs/library.md): how the library works, and the rules chosen for it.
- Architecture decision records, in `docs/adr/`:
  - [0001](docs/adr/0001-single-database.md): one database in every environment.
  - [0002](docs/adr/0002-plain-http-under-compose.md): plain HTTP under compose, for local use only.
  - [0003](docs/adr/0003-health-check-does-not-query-the-database.md): the health check does not query the database.
  - [0004](docs/adr/0004-secrets-generated-on-first-start.md): secrets are generated on first start, never committed.
  - [0005](docs/adr/0005-deleting-a-book-erases-its-borrowing-history.md): deleting a book erases its borrowing history, and the better design.
  - [0006](docs/adr/0006-rules-are-enforced-by-model-validations-only.md): rules are enforced by model validations; the database guarantees only `NOT NULL`, uniqueness and references.
  - [0007](docs/adr/0007-alba-and-pagy-are-conveniences-not-requirements.md): Alba and Pagy are conveniences, not requirements.
  - [0008](docs/adr/0008-the-due-date-is-computed-not-stored.md): the due date is computed from the borrow time, in the library's time zone, not stored.
  - [0009](docs/adr/0009-reminders-are-sent-by-a-daily-sweep.md): reminders are sent by a daily sweep, and missed days are swept by hand.
  - [0010](docs/adr/0010-sent-reminders-are-not-recorded.md): sent reminders are not recorded, so a reminder can be sent twice.

## Possible improvements

- **One shape for every error response.** Today only a validation failure has a body of its own: a 422 with `{"errors": [{"field", "code", "message"}]}`. Every other error gets the right status from Rails' defaults, in a different shape: `{"status": 404, "error": "Not Found"}` under `/v1`, a bare 415 for a body that is not JSON, and for an unknown route a body that depends on the request's `Accept` header (empty for plain `curl`). Standardising on one shape, such as RFC 9457 problem details (`application/problem+json`), would let a client handle every failure the same way. Errors raised before a controller runs (unknown routes, unparseable JSON) would need a custom `config.exceptions_app`, and a 500 must never reveal the exception's message.
- **Borrowing as a log of events.** Today a borrowing is one row that is updated when the book comes back: it records when the book was borrowed and, once it is returned, when it came back. Instead, every borrow and every return could be stored as its own row that is never changed afterwards. A book's status would then be read from its most recent event (borrowed, or returned), and its borrowing history would be the list of its events. Nothing would be overwritten, so the record of what happened at the desk would be complete. In exchange, working out a book's status means finding its latest event, and the rule that a book is out with only one reader at a time can no longer be a unique index on open borrowings: it needs another guarantee, such as a lock on the book while an event is recorded. This is only a possibility, not a plan.
