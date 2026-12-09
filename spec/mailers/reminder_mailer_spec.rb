# frozen_string_literal: true

require "rails_helper"

RSpec.describe ReminderMailer, type: :mailer do
  let(:reader) { create(:reader, name: "Przykładowa, Anna", email: "anna@example.org") }
  let(:lalka) { create(:book, serial_number: "004512", title: "Lalka", author: "Prus, Bolesław") }

  # A borrowing by the reader, made at the given time in Wrocław.
  def borrow(book, at:, reader: self.reader)
    create(:borrowing, book:, reader:, borrowed_at: Time.zone.parse(at))
  end

  def deliver(kind, due_on:)
    described_class.with(reader:, due_on:).public_send(kind).deliver_now
    ActionMailer::Base.deliveries.last
  end

  describe "the due-soon reminder" do
    it "tells the reader which book to bring back, and on which day" do
      borrow(lalka, at: "2026-12-09 14:05")

      mail = deliver(:due_soon, due_on: Date.new(2027, 1, 8))

      expect(mail[:to].decoded).to eq('"Przykładowa, Anna" <anna@example.org>')
      expect(mail.from).to eq(["library@example.org"])
      expect(mail.subject).to eq("Your library book is due back on Friday, 8 January 2027")
      expect(mail.body.decoded).to eq(<<~TEXT)
        Dear Przykładowa, Anna,

        The book you borrowed is due back on Friday, 8 January 2027:

        - Lalka, by Prus, Bolesław (serial number 004512)

        Please bring it back to the library by then.
      TEXT
    end

    # Recorded out of order, so that the list follows the time each book was borrowed, not the order of the records.
    it "lists several books due the same day, in the order they were borrowed" do
      borrow(create(:book, serial_number: "000777", title: "Quo vadis", author: "Sienkiewicz, Henryk"), at: "2026-12-09 16:30")
      borrow(lalka, at: "2026-12-09 09:15")

      mail = deliver(:due_soon, due_on: Date.new(2027, 1, 8))

      expect(mail.subject).to eq("Your library books are due back on Friday, 8 January 2027")
      expect(mail.body.decoded).to eq(<<~TEXT)
        Dear Przykładowa, Anna,

        The books you borrowed are due back on Friday, 8 January 2027:

        - Lalka, by Prus, Bolesław (serial number 004512)
        - Quo vadis, by Sienkiewicz, Henryk (serial number 000777)

        Please bring them back to the library by then.
      TEXT
    end

    # Between the sweep and the email, the book came back.
    it "is not delivered when the reader has no book due that day left" do
      borrow(lalka, at: "2026-12-09 14:05").update!(returned_at: Time.current)

      described_class.with(reader:, due_on: Date.new(2027, 1, 8)).due_soon.deliver_now

      expect(ActionMailer::Base.deliveries).to be_empty
    end
  end

  describe "the due-day reminder" do
    it "tells the reader which book to bring back today" do
      borrow(lalka, at: "2026-12-09 14:05")

      mail = deliver(:due_day, due_on: Date.new(2027, 1, 8))

      expect(mail[:to].decoded).to eq('"Przykładowa, Anna" <anna@example.org>')
      expect(mail.from).to eq(["library@example.org"])
      expect(mail.subject).to eq("Your library book is due back today")
      expect(mail.body.decoded).to eq(<<~TEXT)
        Dear Przykładowa, Anna,

        The book you borrowed is due back today:

        - Lalka, by Prus, Bolesław (serial number 004512)

        Please bring it back to the library today.
      TEXT
    end

    it "lists several books due today, in the order they were borrowed" do
      borrow(create(:book, serial_number: "000777", title: "Quo vadis", author: "Sienkiewicz, Henryk"), at: "2026-12-09 16:30")
      borrow(lalka, at: "2026-12-09 09:15")

      mail = deliver(:due_day, due_on: Date.new(2027, 1, 8))

      expect(mail.subject).to eq("Your library books are due back today")
      expect(mail.body.decoded).to eq(<<~TEXT)
        Dear Przykładowa, Anna,

        The books you borrowed are due back today:

        - Lalka, by Prus, Bolesław (serial number 004512)
        - Quo vadis, by Sienkiewicz, Henryk (serial number 000777)

        Please bring them back to the library today.
      TEXT
    end

    it "is not delivered when the reader has no book due today left" do
      borrow(lalka, at: "2026-12-09 14:05").update!(returned_at: Time.current)

      described_class.with(reader:, due_on: Date.new(2027, 1, 8)).due_day.deliver_now

      expect(ActionMailer::Base.deliveries).to be_empty
    end
  end
end
