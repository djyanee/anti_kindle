# List borrowings

Status: needs-triage

Chunk 4 shows one book's borrowing history in the book's show. There is no list of borrowings across books, and no way to see one reader's borrowings. Chunk 3's spec once placed a list of borrowings in chunk 4; it was decided on 2026-12-09 that chunk 4 builds only the book's history and that lists of borrowings are a separate feature, to be designed in its own grilling session.

## What to decide

- Whether staff need a list of all borrowings, and which views: everything out now, everything overdue, borrowings in a date range.
- What "overdue" means, as of which day, given that `due_on` is a Warsaw calendar day (ADR 0008). Chunk 5's reminders may settle this first.
- Whether staff need one reader's borrowings, open and returned, and where it lives: a reader show (`.scratch/reader-registration/`) or a filter on a borrowings list.
- The order and paging of each list, following the list conventions of chunk 2.

## Comments
