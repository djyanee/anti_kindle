# The library

How this library works. The `librarian` agent reads this file before answering and treats every line as settled. Edit a line to change the rule.

## Profile

- One-branch public library in a town of about 30,000 people.
- About 45,000 physical books, often with several copies of a popular title. No e-books.
- Nine staff, three of them on the circulation desk.
- Readers register with an email address.

## Fixed by the brief

Requirements the tool was commissioned with, recorded 2026-12-08. They are not the librarian's to change.

- Only library staff use the tool. Readers never use it.
- Each book the library owns has a unique six-digit serial number, a title and an author.
- Each reader has a unique six-digit library card number, a name and a unique email address.
- Each book is borrowed for 30 days.
- The reader gets an email reminder to return the book 3 days before the due date, and another on the due date.
- The tool shows whether each book is available or borrowed, and for a borrowed book, when it was borrowed and by whom.
- The tool keeps each book's full borrowing history: borrow date, return date and the reader's data.
- Staff can add a book, delete a book, list all books, look up one book, and record a borrowing or a return.

## Rules

The librarian's "Our choice" rules that the user has chosen to record, one line each, with the date. A rule is added here only when the user asks.

- 2026-12-08: The serial number is the number on the book's label; staff supply it when adding the book and the tool never generates one.
- 2026-12-09: A serial number is exactly six digits, kept as printed with leading zeros; surrounding spaces are removed, but the tool never pads, so `4512` is refused rather than read as `004512`.
- 2026-12-09: `000000` is accepted like any other six-digit serial number.
- 2026-12-08: A serial number is never changed after the book is added; a wrong number on a book with no borrowings is fixed by deleting and re-adding, and on a book with borrowings by reprinting the label.
- 2026-12-08: Deleting a book always erases its record and its whole borrowing history; nothing of it is kept, and its serial number can be entered again.
- 2026-12-08: A book that is currently borrowed can be deleted too, and its open borrowing is erased with it; a lost book is simply deleted.
- 2026-12-08: Title and author are required free text, kept with the accents and capitals staff typed; the tool does not check the author's format.
- 2026-12-08: Authors are entered surname first by convention; for a book with no personal author staff enter the editor or the organisation, or "Anonymous" when there is neither.
- 2026-12-09: Title and author have surrounding whitespace removed and are otherwise kept exactly as typed, inner spaces included; an entry that is empty afterwards is refused.
- 2026-12-09: Title and author are each at most 255 characters once surrounding whitespace is removed; a longer entry is refused, never cut short.
- 2026-12-08: Several books may share the same title and author; only the serial number is unique.
- 2026-12-09: The list of books is in the order the books were added. Sorting the list, for example by author and title, is a separate feature, not yet designed; see `.scratch/book-list-sorting/`.
- 2026-12-08: Titles file exactly as entered; a leading "A", "An" or "The" is not dropped.
- 2026-12-09: A borrowing and a return are recorded on the day they happen, at the desk; there is no returns box and the tool takes no earlier date.
