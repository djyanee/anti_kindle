# frozen_string_literal: true

# The borrowing's rules live in the model; the database adds NOT NULL, the references and one unique index
# (ADR 0006). The index allows at most one open borrowing per book, which is what stops two simultaneous
# borrows of one book. The due date is not stored (ADR 0008).
class CreateBorrowings < ActiveRecord::Migration[8.1]
  def change
    create_table :borrowings do |t|
      t.references :book, null: false, foreign_key: true, index: false
      t.references :reader, null: false, foreign_key: true
      t.datetime :borrowed_at, null: false
      t.datetime :returned_at

      t.timestamps
    end

    add_index :borrowings, :book_id
    add_index :borrowings, :book_id, unique: true, where: "returned_at IS NULL", name: "index_borrowings_on_book_id_open"
  end
end
