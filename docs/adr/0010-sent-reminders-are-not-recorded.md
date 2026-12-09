---
status: accepted
---

# Sent reminders are not recorded

The tool keeps no record of the reminders it has sent. Nothing in the database stops a reader getting the same reminder twice. Each reminder is sent by its own job, so one email that fails does not stop the others, and a failed job stays in Solid Queue's failed jobs without being retried.

A history of sent emails is a delivery concern, not the library's. It belongs in the mail provider's logs or in monitoring such as Datadog, which this project does not have yet. The library has not asked to see it.

## Considered options

- **A `reminders` table** with a unique index on the borrowing and the kind of reminder, so the database would guarantee "never twice", as ADR 0006 does for other rules. It is a history nobody reads, kept to prevent a duplicate that only a rerun can cause.
- **Two timestamp columns on borrowings.** The same guarantee, and it would break ADR 0006's rule that only a borrowing's return time may be empty.

## Consequences

- **A reader can get a reminder twice** if a day is swept again by hand, for example after an outage (ADR 0009), or if a sweep is rerun after failing halfway. Solid Queue already stops two schedulers from enqueuing the same 08:00 run twice.
- **There are no retries.** A retry after a partial send is how duplicates happen, and a retry is pointless when, for example, the address does not exist. Once a real mail provider is chosen, add retries only for the failures its configuration and responses mark as temporary.
- If "never twice" ever matters, add a delivery record, written in the same transaction that enqueues the email.
- Nothing in the tool shows whether a reader was reminded.
