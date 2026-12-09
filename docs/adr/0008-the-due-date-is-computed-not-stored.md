---
status: accepted
---

# The due date is computed from the borrow time, not stored

A borrowing stores when the book was borrowed (`borrowed_at`) and when it was returned (`returned_at`), both as timestamps. It does not store its due date. The due date is worked out each time it is needed: the calendar day of `borrowed_at` in the library's time zone, plus 30 days, as the brief's 30-day rule says. It is a date, not a time: a book borrowed at 09:00 and one borrowed at 23:30 on the same day are due on the same day.

The library's time zone is `Europe/Warsaw` (the library is in Wrocław), set once as the application's time zone. Timestamps are stored in UTC and shown in Warsaw time with their offset, such as `2026-12-09T14:05:00+01:00`. The due date carries no offset: it is a Warsaw calendar day.

## Considered options

- **Store the due date** when the book is borrowed. A change to the 30-day rule would then apply only to new borrowings, and the due date could be read without any rule. It is a second value to keep in step with `borrowed_at` for a rule that has never changed.
- **A due time** (`borrowed_at` plus 30 days) instead of a due date. The reminders the brief asks for are by day, 3 days before the due date and on it, so a time would only be turned back into a day.
- **Time zones per reader or per client.** Not needed: the library is in one place, and only its staff use the tool. One fixed zone is enough, and is probably more than the problem needs, since the server could run in that zone and nobody would notice. It is set explicitly so that the dates do not depend on where the server runs.

## Consequences

- **If the 30-day rule changes, this logic has to change, and every borrowing moves with it.** Open and returned borrowings alike would show a due date worked out by the new rule. To change the rule without moving them, first add a due-date column back-filled from `borrowed_at` with the old rule, then change the rule for new borrowings only.
- API clients must know that dates and times are the library's, in `Europe/Warsaw`. `borrowed_at` and `returned_at` carry their offset, so a client can convert them, but `due_on` is a Warsaw date with nothing in it to say so. A client in another zone that compares `due_on` with its own "today" can be a day out around midnight. The README must say this.
- Twice a year Warsaw changes its clocks, so the offset in a timestamp is `+01:00` in winter and `+02:00` in summer. The 30-day period counts calendar days, so it is not affected.
