# frozen_string_literal: true

# The reader's rules live in the model; the database adds only NOT NULL and the unique indexes (ADR 0006).
# Emails are lowercased before saving, so a plain unique index on email is unique ignoring case.
class CreateReaders < ActiveRecord::Migration[8.1]
  def change
    create_table :readers do |t|
      t.string :card_number, null: false
      t.string :name, null: false
      t.string :email, null: false

      t.timestamps
    end

    add_index :readers, :card_number, unique: true
    add_index :readers, :email, unique: true
  end
end
