# Design decisions in brief

A short guide for reviewers to the choices made in this library API: what was decided, why, and what was weighed against it. The full record, with every source, is in `docs/improvements-and-concerns.md`.

## Added beyond the brief

The brief invites extra logic with a short reason for each. This is everything the tool does that the brief did not ask for.

**For staff at the desk**

- **Find a reader by library card number** (`GET /v1/readers?card_number=`). A borrowing needs the reader's id, and staff have the card in hand, not the id.
- **Find a book by serial number** (`GET /v1/books?serial_number=`), for the same reason: staff have the label on the book, not its id.
- **Lists come a page at a time**, 20 items to a page. The library has about 45,000 books, too many for one response.
- **Each borrowing shows its due date** (`due_on`), so staff can tell the reader when to bring the book back.
- **Looking up a book shows its open borrowing on its own** (`borrowing`), as well as in the history, so staff find the borrowing to return without searching the history.

**Keeping the records right**

- **A book is out with one reader at a time.** Borrowing a book that is already out gets a 422 `taken`, even when two desks send the request at the same moment: a unique index in the database backs the model's check.
- **A return names the borrowing, not the book**, and a borrowing that has already been returned cannot be returned again (422 `already_returned`). A repeated or delayed return can then never end a later borrowing of the same book.
- **Two books cannot share a serial number, even when they are added at the same moment**: the database's unique index catches what the model's check misses, and the answer is the same 422 `taken`.
- **Surrounding spaces are trimmed** from every text value, and emails are lowercased, so `" 004512 "` finds the book and `Ann@X.org` and `ann@x.org` are one reader.

**Reminders**

- **One email per reader per due date**, listing all of that reader's books due that day, rather than one email per book.
- **Each email checks the books again just before it is written**, so a book returned or deleted since the morning's check is left out, and a reader with no books left gets no email.
- **A missed day can be sent by hand.** Each check takes a date, and the README explains which missed days to send and which to skip.

**The API's shape**

- **Every route starts with `/v1`**, so the API can change later without breaking its users.
- **Only JSON request bodies are accepted** (anything else gets a 415), which catches a forgotten `Content-Type` header at once.
- **Every validation error is a 422 naming each wrong field with a fixed code**, such as `blank` or `taken`, so a program can act on it without reading the message.

**Running and checking it**

- **Demo data** with 21 books and 10 readers, covering every reminder case and the unusual books, so the tool can be tried at once. One command redates it to today.
- **Secrets generated on first start**, and the app connects to the database as a role that is not a superuser, so nothing secret is in the repository.
- **Health checks**: the app waits for the database's check before it starts, and `docker compose` reports the app healthy from `/up`.
- **CI on GitHub** runs style and security checks, the tests and a full `docker compose` start. `bin/smoke` runs the same start locally.
- **Design records**: a glossary, ADRs, and `docs/library.md` with the library's rules as decided with the librarian agent (see the last section).

## Books and readers

- **A book is one physical copy.** Two copies of the same novel have two serial numbers, as in a real library, and the same title and author.
- **Serial numbers and library card numbers are exactly six digits, kept as printed.** `4512` is refused rather than read as `004512`, so a typing slip is caught instead of being recorded against another book.
- **Deleting a book removes it and its whole borrowing history, even while it is out.** This is the brief's "delete a book" taken literally, and it is knowingly not ideal: the history is lost, and a borrowed book disappears from under its reader. The better design is written down but not built: erase only a book never borrowed, keep a book with history out of the list but on record, and refuse to delete a book that is out.
- **Each book is addressed by a number the API gives it, never reused.** A delete sent with an old link can therefore never hit a newer book that was given the same serial number.
- **Readers come only from the demo data.** The brief lists no way to add one; registering readers is left for later. One result is that a reviewer cannot try the reader rules through the API (six-digit card numbers, unique card numbers and unique emails). They are in the `Reader` model and covered by its model tests, and they will apply to any registration endpoint added later.
- **An email address is one reader whatever its capitals**: `Ann@X.org` and `ann@x.org` are the same.
- **Borrowings and returns are recorded at the moment the request arrives**, with no way to give an earlier date. The library has no returns box, so everything happens at the desk.

## The API

- **Every route except the health check, `/up`, starts with `/v1`**, so the API can change later without breaking its users.
- **Only JSON request bodies are accepted.** Anything else gets a clear "415" answer, which catches the most common `curl` mistake, a forgotten `Content-Type` header.
- **Every validation error is a 422**, naming each field that is wrong with a fixed code a program can check, such as `blank` or `taken`. Other errors get Rails' short standard answer, or no body at all, so not every error looks the same; one format for all of them is listed as an improvement.
- **Lists come 20 items to a page.** The library has about 45,000 books, too many for one response. A bad page number is read as page 1, and a page past the end is simply empty.
- **The book list is in the order the books were added.** Sorting by author and title was left as a separate feature, because doing it properly needs its own design: accented letters, titles starting with "The", and speed across 45,000 books.
- **Two helper libraries, Alba (turning records into JSON) and Pagy (pages), are conveniences, not needs.** A few lines of plain code could replace either, and that choice should be weighed again on a real project.
- **Looking up a book shows its whole borrowing history, newest first, on one page.** A copy borrowed every month for twenty years has about 240 entries, which is small. If histories ever grow much larger, the history should move to its own paged address.
- **The history shows each reader as their record is now**, not as it was when they borrowed. Readers cannot be edited yet, so the two are the same today.
- **Looking up a book costs three database queries however long its history is**, and a test makes sure it stays that way.

## Dates and times

- **All dates and times are the library's, in Wrocław (`Europe/Warsaw`).** The due date is a Warsaw calendar day with no time zone in it, so an API user elsewhere must keep that in mind around midnight. A fixed time zone is probably more than a one-branch library needs, but it means the dates do not depend on where the server runs.
- **The due date is worked out, not stored**: 30 days after the day the book was borrowed. The trade-off is that if the 30-day rule ever changes, every due date, past ones included, changes with it.
- **Two returns of the same book sent at the same instant are not blocked.** Both succeed and the book is returned either way, so a lock would add nothing.

## Reminders

- **Once a day at 08:00, the tool checks who has books due in 3 days and who has books due today.** This was chosen over scheduling two reminders whenever a book is borrowed: those would have to be found and cancelled every time a book is returned or deleted, or the 30-day rule changes.
- **One email per reader per due date**, listing all of that reader's books due that day. Books due on different days get different emails.
- **The tool keeps no record of the reminders it sent**, so a reader can get one twice if a day is run again by hand. A history of sent emails belongs with the mail provider or a monitoring service.
- **If the server is down at 08:00, that day's reminders are skipped, not sent late.** The README explains how to work out which days were missed and send them by hand, and which to skip so that no email says "due today" on the wrong day.
- **No automatic retries until a real mail provider is chosen.** A retry can send a duplicate, and retrying an address that does not exist is pointless. With many emails, sending should later be split into batches.
- **No real email is sent.** Each reminder is written to a file inside the container. Polish letters look like codes such as `=C3=B3` in those files: that is standard email encoding, which mail apps display correctly.

## Running and delivering it

- **`docker compose up` is the only command needed.** It creates the database, loads demo data the first time, and generates its own passwords and keys, so nothing secret is in the repository, as it would be handled for a real application.
- **One database in every environment.** Rails would set up three in production, for loads this library will never have.
- **Plain HTTP on localhost only.** This setup is for trying the API locally; a real deployment would need HTTPS first.
- **The health check, `/up`, does not touch the database**, so a short database hiccup does not make the app look broken.
- **The demo data covers every reminder case and the unusual books** (no personal author, entered as "Anonymous"; an organisation as author; three copies of one title). It is dated from the day it was loaded and can be redated with one command.
- **The data rules live in the Rails models**; the database itself guarantees only required fields, uniqueness and links between records. Matching database checks should be added before anything writes data around the app, such as a bulk import.
- **CI on GitHub runs three jobs**: style and security checks, the tests, and a full `docker compose` start.

## Code and tests

- **The code is kept simple and close to Rails conventions.** An early version was cut back after review for being over-engineered.
- **Every endpoint has request tests**, and the book and reader rules also have model tests.

## Known small gaps, accepted

- A NUL character in the middle of a title, an author or a serial number, or of a serial number searched for, gets a 500 error instead of a 422. One at either end is trimmed away.
- An id written oddly, such as `1abc` or `01`, reaches book 1.

## Possible improvements

- **One format for every error response**, so a client can handle every failure the same way.
- **Record each borrow and each return as its own entry that is never changed.** A book's status and history would be read from those entries, so nothing is ever overwritten.
- **Withdraw books instead of erasing them**, as described under Books and readers.
- **Not built yet, each written up as a follow-up**: sorting the book list, registering readers, and lists of borrowings across books or for one reader.

## How the library's rules were decided

The brief says what the tool must do, not how a library works. To avoid guessing, the developer built a "librarian" AI agent: a senior librarian at an invented one-branch library, who answers questions about library practice, marks each rule as common practice or this library's own choice, and points out related cases. It is told to read only the library's documents, never the code, and it never decides; the developer asks it and makes the call. The rules chosen are kept, dated, in `docs/library.md`, so its answers stay consistent.

It settled questions such as whether copies share a serial number, what to enter for a book with no author, and what deleting a book should mean. On deleting, the developer chose differently from its advice, and its advice is kept as the better design.
