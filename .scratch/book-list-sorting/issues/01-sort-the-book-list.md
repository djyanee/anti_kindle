# Sort the book list

Status: needs-triage

The book list is in the order the books were added (by id), as decided in chunk 2. Sorting it is a separate feature, to be designed in its own grilling session rather than added to another chunk.

## What to decide

- The sort order. The library's earlier wish was by author, then title, then serial number, ignoring capital letters. It was replaced in `docs/library.md` on 2026-12-09 and is a starting point, not a decision.
- Whether a leading "A", "An" or "The" is ignored when sorting titles. `docs/library.md` currently says titles file exactly as entered.
- Whether staff choose the order per request, or the list always has one fixed order.
- How accents and punctuation sort. Found in chunk 2: the development database sorts with ICU `en-US`, while the compose database uses glibc `en_US.utf8`. They can order the same names differently, so a test that passes on a developer's machine could fail under compose. Naming a collation in the query avoids that.
- How a sorted order works with paging. Offset paging over a sort on text needs an index on the same expressions to stay fast across about 45,000 books.

## Comments
