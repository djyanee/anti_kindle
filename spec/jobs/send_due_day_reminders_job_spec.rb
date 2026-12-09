# frozen_string_literal: true

require "rails_helper"

RSpec.describe SendDueDayRemindersJob, type: :job do
  let(:anna) { create(:reader, name: "Nowak, Anna", email: "anna@example.org") }

  before { travel_to Time.utc(2027, 1, 5, 7, 0, 0) }

  it "gives a reader whose book is due that day a due-day reminder" do
    borrow(anna, at: "2026-12-06 14:05")

    sweep(Date.new(2027, 1, 5))

    expect(sent).to eq([[["anna@example.org"], "Your library book is due back today"]])
  end

  # Due on 6 and 8 January, 1 and 3 days ahead, and on 4 January, the day before: the library sends no overdue notices.
  it "gives nothing for books due on other days" do
    borrow(anna, at: "2026-12-07 14:05")
    borrow(anna, at: "2026-12-09 14:05")
    borrow(anna, at: "2026-12-05 14:05")

    sweep(Date.new(2027, 1, 5))

    expect(sent).to be_empty
  end

  # The books it lists are the mailer spec's to check.
  it "gives a reader with two books due the same day one reminder" do
    borrow(anna, at: "2026-12-06 10:00")
    borrow(anna, at: "2026-12-06 16:00")

    sweep(Date.new(2027, 1, 5))

    expect(sent).to eq([[["anna@example.org"], "Your library books are due back today"]])
  end

  it "gives two readers one reminder each" do
    piotr = create(:reader, name: "Kowalski, Piotr", email: "piotr@example.org")
    borrow(anna, at: "2026-12-06 10:00")
    borrow(piotr, at: "2026-12-06 16:00")

    sweep(Date.new(2027, 1, 5))

    expect(sent).to contain_exactly(
      [["anna@example.org"], "Your library book is due back today"],
      [["piotr@example.org"], "Your library book is due back today"]
    )
  end

  it "gives nothing for a book that has been returned" do
    create(:borrowing, :returned, reader: anna, borrowed_at: Time.zone.parse("2026-12-06 14:05"))

    sweep(Date.new(2027, 1, 5))

    expect(sent).to be_empty
  end

  describe "the day it sweeps" do
    # 23:30 UTC on 4 January is 00:30 on 5 January in Wrocław.
    it "sweeps today in Wrocław when given no day" do
      travel_to Time.utc(2027, 1, 4, 23, 30, 0)
      borrow(anna, at: "2026-12-06 14:05")

      sweep

      expect(sent).to eq([[["anna@example.org"], "Your library book is due back today"]])
    end

    # Today is 5 January. Swept for 8 January, the book due then gets that day's due-day reminder.
    it "sweeps the day it is given, not today" do
      borrow(anna, at: "2026-12-09 14:05")

      sweep(Date.new(2027, 1, 8))

      expect(sent).to eq([[["anna@example.org"], "Your library book is due back today"]])
    end
  end

  describe "the library's days, in Wrocław's time zone" do
    # 23:30 UTC on 31 December is 00:30 on 1 January in Wrocław, so the book is due on 31 January.
    before { create(:borrowing, reader: anna, borrowed_at: Time.utc(2026, 12, 31, 23, 30, 0)) }

    it "reminds a book borrowed just after midnight in Wrocław on its Wrocław due date" do
      sweep(Date.new(2027, 1, 31))

      expect(sent).to eq([[["anna@example.org"], "Your library book is due back today"]])
    end

    it "does not remind it a day early, as a UTC day would" do
      sweep(Date.new(2027, 1, 30))

      expect(sent).to be_empty
    end
  end
end
