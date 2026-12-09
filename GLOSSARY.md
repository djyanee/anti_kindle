# Library

The tool library staff use to track the books the library owns and whether each one is available or borrowed.

## Language

**Book**:
One physical copy the library owns, identified by its serial number. Several books may share the same title and author.
_Avoid_: Copy, item, title (for the record)
_Note_: The work that a book is a copy of is not modelled. A **Work** that groups the books sharing a title and author is a possible extension.

**Serial number**:
The six-digit number printed on a book's label, which identifies that book and no other.
_Avoid_: Barcode, accession number, ID

**Available**:
The status of a book that is not out with a reader.
_Avoid_: In stock, on the shelf

**Borrowed**:
The status of a book that is out with a reader.
_Avoid_: Checked out, on loan, lent

**Reader**:
A person registered with the library who can borrow books.
_Avoid_: Member, patron, user, borrower

**Library card number**:
The six-digit number on a reader's library card, which identifies that reader and no other.
_Avoid_: Member number, patron ID, card ID

**Borrow**:
To record that a reader has taken a book away, starting a borrowing.
_Avoid_: Check out, lend, issue

**Return**:
To record that a borrowed book is back, ending its borrowing.
_Avoid_: Check in, give back

**Due date**:
The day a borrowed book should be back: 30 days after the day it was borrowed.
_Avoid_: Return date (that is the day it actually came back), deadline

**Reminder**:
An email telling a reader that books they borrowed are due back on a given day. One reminder covers all of that reader's books due on that day.
_Avoid_: Notice (an overdue notice is a different thing), notification, alert

**Due-soon reminder**:
The reminder sent 3 days before the due date.
_Avoid_: First reminder, early reminder

**Due-day reminder**:
The reminder sent on the due date.
_Avoid_: Final reminder, last reminder

**Borrowing**:
One reader having one book, from the day it is borrowed until it is returned. A book's borrowing history is all of its borrowings.
_Avoid_: Loan, lend, checkout, borrowing record

**Add**:
To enter a book the library owns into the tool, under the serial number on its label.
_Avoid_: Create, register, catalogue, accession

**Delete**:
To remove a book from the tool together with its whole borrowing history, leaving nothing behind.
_Avoid_: Withdraw, archive, remove
