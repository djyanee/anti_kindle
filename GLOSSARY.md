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

**Borrowing**:
One reader having one book, from the day it is borrowed until it is returned. A book's borrowing history is all of its borrowings.
_Avoid_: Loan, lend, checkout, borrowing record

**Add**:
To enter a book the library owns into the tool, under the serial number on its label.
_Avoid_: Create, register, catalogue, accession

**Delete**:
To remove a book from the tool together with its whole borrowing history, leaving nothing behind.
_Avoid_: Withdraw, archive, remove
