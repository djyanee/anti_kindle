# frozen_string_literal: true

# The two reminders of the daily sweep (ADR 0009). Each is given the reader and the due date, and finds that
# reader's books due that day when it runs, so a book returned or deleted since the sweep is left out.
class ReminderMailer < ApplicationMailer
  before_action :find_borrowings

  def due_soon
    return if @borrowings.none?

    mail to: recipient, subject: "Your library #{books_are} due back on #{@due_on}"
  end

  def due_day
    return if @borrowings.none?

    mail to: recipient, subject: "Your library #{books_are} due back today"
  end

  private

  # When every book due that day came back, or was deleted, since the sweep, the action calls no mail and
  # nothing is delivered.
  def find_borrowings
    @reader = params[:reader]
    @due_on = params[:due_on].strftime("%A, %-d %B %Y")
    @borrowings = Borrowing.open.due_on(params[:due_on]).where(reader: @reader)
      .includes(:book).order(:borrowed_at).load
  end

  def recipient
    email_address_with_name(@reader.email, @reader.name)
  end

  def books_are
    @borrowings.one? ? "book is" : "books are"
  end
end
