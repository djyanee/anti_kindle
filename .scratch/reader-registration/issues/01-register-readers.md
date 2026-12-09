# Register readers through the API

Status: needs-triage

Chunk 3 (borrow and return) needs readers but the brief lists no reader endpoints. It was decided on 2026-12-09 that readers get into the tool through seeds only, so staff cannot register a new reader through the API. Chunk 3 does list readers (`GET /v1/readers`), so a client can find a reader's id to name in a borrowing. Registering readers is a separate feature, to be designed in its own grilling session rather than added to another chunk.

## What to decide

- Which operations staff need beyond the list chunk 3 builds: register a reader, look up one reader. Editing a reader's name or email, and deleting a reader, are further questions.
- What deleting a reader would mean for their borrowings, open or returned, given that ADR 0005 erases a deleted book's history.
- Whether a library card number can ever be freed and given to someone else.
- Found in chunk 4: a book's borrowing history shows each reader's current record, not a copy taken when the book was borrowed. Editing a reader's name or email would change how they appear in every book's history, past borrowings included.

## Comments
