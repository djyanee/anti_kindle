---
status: accepted
---

# Deleting a book erases its borrowing history

Deleting a book removes the book and its whole borrowing history, whether the book was never borrowed, was borrowed and returned, or is out with a reader now. Nothing of it is kept, and its serial number can be entered again. This is the brief's "delete a book" read literally. We know it is bad behaviour and accepted it; the better design is recorded below so that nobody takes this for an oversight.

A book is deleted by its id, not by its serial number. The tool never gives an id to a second book, so a delete aimed at a book that is already gone cannot reach a newer book entered later under the freed serial number.

## What is wrong with it

- The brief also says the tool keeps each book's full borrowing history. That holds only while the book exists: one delete removes every record of who had the book and when.
- A borrowed book can be deleted. The reader then holds a book the tool no longer knows, and no reminder is sent for it.
- A freed serial number can be entered for a different book, while the old label may still be on the deleted one.
- A delete cannot be undone. An id kept from before can never reach a newer book, but a mistyped id deletes a different book and erases its history.

## The better alternative

One delete operation that behaves by the book's history:

| The book | Delete does | Serial number afterwards |
|---|---|---|
| Never borrowed | Erases the record | Free to enter again |
| Borrowed before, now returned | Withdraws it: the record and history stay, and it leaves the list | Taken for good |
| Currently borrowed | Refused | Unchanged |

A record entered by mistake can still be erased and entered again, and no history is ever lost.

## Considered options

- **Always withdraw, never erase.** No history is lost, but a mistyped serial number is taken for good while its real label is still waiting to be used.
- **Two operations**: erase for a mistake, withdraw for a book that leaves the collection. The most precise, but it adds a function the brief does not list.

## Consequences

- From chunk 3 on, deleting a book must also remove everything recorded against it, including an open borrowing.
- Moving to the better alternative later needs a way to mark a book withdrawn and to keep its serial number taken. History erased before that change cannot be recovered.
