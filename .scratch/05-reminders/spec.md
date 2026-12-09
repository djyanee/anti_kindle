# Spec: Reminders

Status: ready-for-agent

Chunk 5 of the library API. See the chunk index in `.scratch/chunks.md`. Decisions recorded as ADRs are cited by number; library rules are in `docs/library.md`; terms are as defined in `GLOSSARY.md`.

## Problem Statement

The brief says a reader gets an email reminder to return a book 3 days before its due date, and another on the due date. The tool records borrowings and works out each due date, but it sends nothing: readers are never reminded, and Solid Queue has been installed since chunk 1 without tables, a worker or a schedule.

## Solution

Every morning at 08:00, Wrocław time, the tool sweeps the books that are out. Each reader with books due in 3 days gets a **due-soon reminder**, and each reader with books due that day gets a **due-day reminder**. One reminder lists all of that reader's books due on that day; books due on different days are never grouped, so a reader can get a due-soon and a due-day reminder on the same morning. A book that has come back is never mentioned.

No real email leaves the tool. In development, reminders are rendered to files under `tmp/mails`, and a sweep is started by hand. Under compose, which runs production, reminders are rendered the same way, to files under `tmp/mails` inside the `web` container, and nothing is sent.

The tool keeps no record of the reminders it sent (ADR 0010). A morning missed because the tool was down is skipped, not caught up; after an outage, someone checks which days were missed and sweeps them by hand (ADR 0009).

## User Stories

1. As a reader, I want an email 3 days before my books are due, so that I have time to bring them back.
2. As a reader, I want an email on the day my books are due, so that I do not forget on the day.
3. As a reader, I want one email for all my books due on the same day, so that my inbox is not filled with near-identical messages.
4. As a reader, I want books due on different days in different emails, so that each email has one clear date.
5. As a reader, I want each book named by its title, author and serial number, so that I know exactly which copies to bring back.
6. As a reader, I want the email to say the due date in words, so that I cannot misread it.
7. As a reader, I want the due-day reminder to say the books are due today, so that its urgency is plain.
8. As a reader, I want my name in the greeting, so that I know the email is meant for me.
9. As a reader, I want no reminder for a book I have already returned, so that I am not chased for something I did.
10. As a reader, I want a book I returned after the morning's sweep but before the email was written left out of it, so that the email is right when it is sent.
11. As a reader, I want no reminder after the due date, because the library sends no overdue notices.
12. As a reader, I want the reminder in the morning, so that I see it in time to act the same day.
13. As a member of staff, I want reminders sent without anyone at the desk doing anything, so that reminding readers costs no staff time.
14. As a member of staff, I want the due day to be Wrocław's day, so that a book borrowed just after midnight is reminded on the same day as the rest of that day's books.
15. As a member of staff, I want a returned or deleted book to drop out of the next sweep automatically, so that nothing has to be cancelled by hand.
16. As a member of staff, I want to sweep a missed day by hand after an outage, so that readers who were not reminded can still be.
17. As a developer, I want to see a reminder as a reader would get it, in a file, so that I can check its wording.
18. As a developer, I want nothing scheduled in development, so that my machine does not send reminders on its own at 08:00.
19. As a developer, I want to start a sweep by hand for any day, so that I can see a reminder for a book I borrowed today without waiting 27 days.
20. As a reviewer, I want `docker compose up` to run the reminders with no extra service, so that the delivered stack stays one command.
21. As a reviewer, I want each reminder under compose written to a file in the container and not sent, so that I can tell the sweep ran without any email leaving the machine.
22. As a reviewer, I want the choice of a daily sweep over jobs scheduled per borrowing written down, so that nobody "fixes" it without knowing why (ADR 0009).
23. As a reviewer, I want it written down that missed days are skipped and how to cover them, so that an outage is followed by a check (ADR 0009).
24. As a reviewer, I want it written down that sent reminders are not recorded and a duplicate is possible, so that nobody mistakes it for an oversight (ADR 0010).
25. As a maintainer, I want one email that fails to leave the others unaffected, so that one bad address does not stop the morning's reminders.
26. As a maintainer, I want failed emails kept in Solid Queue's failed jobs and not retried, so that a retry does not send a duplicate, and so that retries are added only once a mail provider shows which failures are temporary (ADR 0010).
27. As a maintainer, I want the note that large volumes should be sent in batches, so that the sweep is revisited before the library grows past it (ADR 0009).
28. As a maintainer, I want the due-date rule still in one place, so that the sweep can never disagree with the due date the API shows (ADR 0008).
29. As a developer, I want the sweep and the emails pinned by specs with the clock frozen, so that a time zone mistake fails a test instead of reaching a reader.
30. As a developer, I want the smoke script to run a sweep in the production image and check that every job finished, so that I know Solid Queue's tables, the worker and the mailer work under compose.
31. As a developer, I want a spec that reads the production schedule and checks that the sweep runs at 08:00 Wrocław time, so that a typo in the schedule fails a test instead of silently stopping every reminder.

## Implementation Decisions

### The sweep

- Two jobs, one per kind of reminder: `SendDueSoonRemindersJob` and `SendDueDayRemindersJob`. Each sweeps one day, its only argument, defaulting to today in the application's time zone (`Europe/Warsaw`).
- For that day, `SendDueSoonRemindersJob` finds the readers with at least one open borrowing due 3 days later, and `SendDueDayRemindersJob` the readers with at least one open borrowing due that day, both through one `Reader` scope. For each such reader the job enqueues one email (`deliver_later`) of its kind. A reader with books due on both days gets both.
  - Changed 2026-12-09 while implementing: the one `SendRemindersJob` was split into a job per kind.
- Each email job carries the reader, the kind of reminder and the due date, never the borrowings (see The emails).
- The sweep reads borrowings as they stand when it runs. Returns, deleted books and the 30-day rule need nothing else (ADR 0009).
- It enqueues every reminder of the day at once. A comment points to ADR 0009's note on batching for large volumes.
- No retries, on the sweep or on the email jobs (ADR 0010). `ApplicationJob` stays without `retry_on`; Action Mailer's delivery job retries nothing by default. A comment on each job points to ADR 0010.

### Finding books by due date

- The due date is not stored (ADR 0008). `Borrowing` gets a scope for borrowings due on a given day, defined beside `DAYS_UNTIL_DUE` and `#due_on`: borrowed at any time during the Warsaw calendar day `DAYS_UNTIL_DUE` days before it. It is a range on `borrowed_at`, from the start of that Warsaw day up to the start of the next, so a database index on `borrowed_at` could serve it and no SQL time zone function is involved.
- `#due_on` and the scope are the two readings of one rule, and a comment says that changing one means changing the other. The specs below pin them to the same boundaries.
- No index is added. A daily query over open borrowings in a library of 45,000 books does not need one.

### The emails

- A `ReminderMailer` with two actions, `due_soon` and `due_day`, each given the reader and the due date (as mailer params).
- Each action loads that reader's open borrowings due on that day, with their books, when the job runs. If none is left, because every book was returned or deleted since the sweep, the action does not call `mail` and nothing is delivered.
- Plain text only, in English: a text template per action, no HTML part.
- From `library@example.org`, set once on `ApplicationMailer`, replacing the generated `from@example.com`. `example.org` is a reserved domain, as in the seeds.
- To the reader's email, addressed by name.
- **Subject**:
  - Due-soon: "Your library book is due back on Friday, 8 January 2027", or "Your library books are due back on …" for several.
  - Due-day: "Your library book is due back today", or "books are" for several.
- **Body**: a greeting with the reader's name; the due date in words, or "today" for the due-day reminder; one line per book with its title, author and serial number, in the order the books were borrowed; a request to bring them back to the library. No reply address, no renewal path, no link (there is no reader-facing site).
- Dates in words are English, weekday included, day without a leading zero, such as "Friday, 8 January 2027".
- Polish wording is a later decision.

### Scheduling and the worker

- Solid Queue's tables go in the main database through an ordinary migration (ADR 0001), generated from the schema Solid Queue ships. No `connects_to` is configured.
- The worker, dispatcher and scheduler run inside the `web` container through Solid Queue's Puma plugin, enabled by `SOLID_QUEUE_IN_PUMA` in the `web` service's environment in `docker-compose.yml`, with a comment pointing to ADR 0009. There is no new compose service. The entrypoint has run `db:prepare`, Solid Queue's tables included, before Puma starts.
- `recurring.yml` gets the sweeps under `production` only: `SendDueSoonRemindersJob` and `SendDueDayRemindersJob`, each at 08:00 every day, with `Europe/Warsaw` written into the schedule so that it does not depend on the server's zone. It sits beside the generated hourly cleanup of finished jobs, which stays.
- Development keeps the `async` adapter and schedules nothing. Test keeps the `:test` adapter.

### Delivery

- **Development**: Rails' own `:file` delivery method, with no gem. Each email is appended, as a whole message with its headers, to `tmp/mails/<recipient's address>`.
  - Changed 2026-12-09 while implementing: `letter_opener_web` and its inbox at `/letter_opener` were dropped for files in `tmp/mails`.
- To see a reminder in development: start a sweep for a day from `bin/rails console`, not `bin/rails runner`. With the `async` adapter, a runner can exit before the email jobs it enqueued have run, and their emails are lost. A comment on each job says so. Borrowing a book and sweeping the day 27 days later with `SendDueSoonRemindersJob` shows a due-soon reminder; 30 days later with `SendDueDayRemindersJob`, a due-day reminder.
- **Production** (compose): the same `:file` delivery method, with a comment citing the brief ("no real emails"). Each email is appended to `tmp/mails/<recipient's address>` inside the `web` container, read with `docker compose exec web cat tmp/mails/<address>`. The files are not on a volume, so they are gone when the container is removed. Nothing is sent.
  - Changed 2026-12-09 while implementing: production first had `perform_deliveries = false` and logged one "Skipped delivery" line per email; it now renders to files like development, and logs no line of its own.
- **Test**: `:test`, unchanged.

### Covering a missed day

- After an outage, a missed day is swept by running both jobs for that day inside the `web` container with `docker compose exec web bin/rails runner`. In production the adapter is Solid Queue, so the email jobs land in the database and the worker sends them; the runner exiting loses nothing.
- Books returned since then are left out. A reader already reminded that day is reminded again (ADR 0010).
- The README's operator section, chunk 6, gives the command and the check (noted under chunk 6 in `.scratch/chunks.md`).

### Smoke script

Extends `bin/smoke`. Chunk 1's rule is that the script drives the stack only through the published port; this chunk makes one exception, written in the script's header: `docker compose exec web bin/rails runner`, judged by its exit status. No endpoint starts a sweep, and nothing else tests Solid Queue in the production image.

- After the first start, while the smoke book is borrowed, sweep the day 27 days after today with `SendDueSoonRemindersJob`. Its due-soon reminder is enqueued to Solid Queue.
- Then, through the same runner, wait up to a short limit until Solid Queue has no jobs left to run, and fail if any job failed or if no email job finished. The runner exits non-zero on failure, and the script prints the reason.
- Through the same runner, check that the due-soon reminder was written to `tmp/mails` in the container.
- Everything else in the script is unchanged.

### Documentation

- ADRs 0009 and 0010, written while grilling.
- `.scratch/chunks.md`: chunk 5's description corrected, and the README notes for chunk 6 added.
- The README itself is chunk 6's.

## Testing Decisions

A good test checks what someone outside can observe. For an HTTP endpoint that is the response; here nothing is requested, so it is the emails: who gets one, of which kind, with what in it. Tests do not assert on queries, scopes, job classes enqueued or the order of calls.

- **A job spec for each sweep**, with the clock frozen and enqueued jobs performed, observing the delivered emails:
  - A book due in 3 days gives its reader a due-soon reminder from `SendDueSoonRemindersJob`; a book due that day, a due-day reminder from `SendDueDayRemindersJob`.
  - Books due on other days give that job nothing: for the due-soon job 2 or 4 days ahead, that day or already past; for the due-day job 1 or 3 days ahead or already past.
  - A returned book gives nothing.
  - One reader with two books due the same day gets one email.
  - Two readers get one email each.
  - The Warsaw day boundary: a book borrowed at 23:30 UTC on 31 December was borrowed on 1 January in Warsaw, so it is due on 31 January: due-soon reminded on 28 January, not 27 January; due-day on 31 January, not 30 January.
  - With no day given, the sweep uses today's Warsaw date: at 23:30 UTC on a winter day it sweeps the next day.
  - Given a day, it sweeps that day, not today.
- **A mailer spec** for each action: recipient, sender, subject and body for one book and for several (singular and plural subjects, every book's title, author and serial number, the due date in words or "today"); and nothing delivered when the reader has no open borrowing due that day left.
- **A spec for the recurring schedule**, the one test of configuration in this chunk, because a mistake there shows only as reminders that never arrive. It loads the production entries of `recurring.yml` as Solid Queue loads them, and checks that:
  - each sweep's entry is valid, runs its job and passes it no day, so the job sweeps today;
  - each one's next run after 07:59 Warsaw time is 08:00 that day, and after 08:01 it is 08:00 the next day;
  - it stays at 08:00 Warsaw time across both clock changes, shown as `+01:00` in winter and `+02:00` in summer, not drifting by an hour with UTC.
  A comment says why configuration is tested here.
- **No spec** for the Puma plugin or the development delivery method: they are configuration, and the smoke script covers the worker.
- **The smoke script** is the only test of Solid Queue's tables, the worker and the mailer in the production image, under compose.

Prior art: the date specs in the borrow and show request specs (frozen clock, Warsaw boundaries), the reader and borrowing factories (with the borrowing factory's `:returned` trait), and `spec/models/book_spec.rb` for spec layout.

## Out of Scope

- Any record of sent reminders, and any guarantee against a duplicate (ADR 0010).
- Retries for failed emails (ADR 0010).
- Catching up a missed day automatically (ADR 0009).
- Overdue notices, or any reminder after the due date.
- Sending in batches (ADR 0009 notes when it would be needed).
- A scheduler in development.
- Any inbox, in development or under compose, and logging the email's content.
- A real mail provider, SMTP settings and delivery monitoring.
- An endpoint to start a sweep or to see what was sent.
- HTML emails and Polish wording.
- The README's operator section and how-to (chunk 6).

## Further Notes

Decided while grilling this chunk, on 2026-12-09:

- A daily sweep at 08:00 Warsaw time, not jobs scheduled per borrowing, because scheduled jobs stay queued when the data changes and need extra work to remove or reschedule: ADR 0009.
- Missed days are skipped and are checked and covered after an outage: ADR 0009.
- Sent reminders are not recorded; history belongs in monitoring such as Datadog; no retries until a mail provider's responses show which failures are worth retrying: ADR 0010. The chunk plan's "never twice" was dropped.
- One reminder per reader per kind per day, grouping only books with the same due date.
- The scheduler and worker run in Puma inside `web`, not as a separate service.
- Development renders reminders to files in `tmp/mails` (changed from `letter_opener_web` while implementing); production renders them to files in `tmp/mails` inside the container and sends nothing (changed while implementing); no Rails mailer previews and no logging of content.
- Development schedules nothing; sweeps there are started by hand.
- The smoke script gets one `compose exec` exception.
- An email job carries the reader, the kind and the due date, and the mailer finds the books when it runs.
- `GLOSSARY.md`: new terms **Reminder**, **Due-soon reminder** and **Due-day reminder**.

- The 08:00 entry in `recurring.yml` gets its own spec, so that a mistake in it fails a test rather than silently stopping reminders.

No question needed the librarian, and no new library rule was recorded.
