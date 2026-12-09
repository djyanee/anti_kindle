---
status: accepted
---

# Reminders are sent by a daily sweep

Once a day, at 08:00 in the library's time zone, two recurring Solid Queue jobs, one per kind of reminder, sweep the open borrowings: one sends each reader a due-soon reminder for their books due in 3 days, the other a due-day reminder for their books due that day. One reader gets one email per kind per day, covering every book of theirs due that day; books with different due dates are never grouped. The sweep reads the borrowings as they stand at that moment, so a return, a deleted book or a change to the 30-day rule (ADR 0008) is taken into account without anything else to update.

The sweep takes the day it sweeps for, defaulting to today, so a missed day can be swept by hand.

The scheduler and the worker run inside the `web` container, through Solid Queue's Puma plugin, with their tables in the main database (ADR 0001). In development nothing is scheduled: jobs run in-process, and a sweep is started by hand when wanted.

## Considered options

- **Jobs scheduled per borrowing.** Borrowing a book would enqueue two jobs, one for each reminder day. The jobs would stay scheduled when the data changes: a return or a deleted book would need its jobs found and removed, or every job would have to check again before sending, and a change to the 30-day rule would need every waiting job rescheduled. After downtime, Solid Queue would run every missed job at once.
- **A cron container running a rake task.** A second image or service to keep, for what Solid Queue's recurring tasks already do.
- **A separate `jobs` service in compose.** It would have to wait for the `web` container's migrations, and it would be one more service to start and watch, for a one-branch library's load.

## Consequences

- **A missed run is skipped, not caught up.** If the app is down at 08:00, Solid Queue does not run that day's sweep later, and that day's reminders are not sent. After an outage, someone must check which days were missed and sweep them by hand. The README's operator section (chunk 6) says how.
- The API and the jobs share one process. Restarting `web` restarts the worker, and a busy worker takes CPU from the API.
- The sweep enqueues every reminder of the day at once. With many emails, or a mail provider that limits its rate, the sending should be split into batches.
