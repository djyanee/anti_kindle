# frozen_string_literal: true

# The book's rules live in the model; the database adds only NOT NULL and the unique index (ADR 0006).
# The unique index is what stops two simultaneous adds of one serial number.
class CreateBooks < ActiveRecord::Migration[8.1]
  def change
    create_table :books do |t|
      t.string :serial_number, null: false
      t.string :title, null: false
      t.string :author, null: false

      t.timestamps
    end

    add_index :books, :serial_number, unique: true
  end
end
