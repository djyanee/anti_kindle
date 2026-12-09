# frozen_string_literal: true

require "rails_helper"

# The seeds hold one reader per reminder case, dated from the day they run. This checks that today's two sweeps
# send exactly the seeded reminders, so the seeds cannot drift from the rules (the 30 days, the Warsaw day).
RSpec.describe "db/seeds.rb" do # rubocop:disable RSpec/DescribeClass
  include ActiveJob::TestHelper

  let(:due_soon_one) { "Your library book is due back on Friday, 8 January 2027" }
  let(:due_soon_many) { "Your library books are due back on Friday, 8 January 2027" }
  let(:due_day_one) { "Your library book is due back today" }
  let(:due_day_many) { "Your library books are due back today" }

  def seed
    Rails.application.load_seed
  end

  def sweep_today
    ActionMailer::Base.deliveries.clear
    perform_enqueued_jobs do
      SendDueSoonRemindersJob.perform_now
      SendDueDayRemindersJob.perform_now
    end
    ActionMailer::Base.deliveries.map { |mail| [mail.to.first, mail.subject] }
  end

  def snapshot
    {
      readers:    Reader.order(:card_number).pluck(:card_number, :name, :email),
      books:      Book.order(:serial_number).pluck(:serial_number, :title, :author),
      borrowings: Borrowing.joins(:book, :reader).order("books.serial_number", :borrowed_at)
        .pluck("books.serial_number", "readers.card_number", :borrowed_at, :returned_at)
    }
  end

  # 08:00 in Wrocław on Tuesday, 5 January 2027.
  before { travel_to Time.utc(2027, 1, 5, 7, 0, 0) }

  it "gives today's sweeps exactly the seeded reminder cases" do
    seed

    # Marek (overdue, or due in 1, 2 or 4 days), Katarzyna (returned), Paweł (due in 10 days) and Anna (history
    # only) get nothing. Ewa's book was borrowed at 00:30 in Wrocław, 23:30 UTC the day before.
    expect(sweep_today).to contain_exactly(
      ["jan.testowy@example.org", due_soon_one],
      ["maria.zmyslona@example.org", due_soon_many],
      ["piotr.fikcyjny@example.org", due_day_one],
      ["zofia.wymyslona@example.org", due_day_many],
      ["tomasz.probny@example.org", due_soon_one],
      ["tomasz.probny@example.org", due_day_one],
      ["ewa.pokazowa@example.org", due_soon_one]
    )
  end

  it "changes nothing when run twice on the same day" do
    seed
    first = snapshot

    seed

    expect(snapshot).to eq(first)
  end

  it "dates the reminder cases from the day it is run again" do
    seed
    create(:borrowing, book: Book.find_by!(serial_number: "000000"), reader: Reader.find_by!(card_number: "000101"))
    travel_to Time.utc(2027, 1, 20, 7, 0, 0)

    seed

    expect(Book.find_by!(serial_number: "000000").borrowings).to be_empty
    expect(sweep_today.map(&:first)).to contain_exactly(
      "jan.testowy@example.org", "maria.zmyslona@example.org", "piotr.fikcyjny@example.org",
      "zofia.wymyslona@example.org", "tomasz.probny@example.org", "tomasz.probny@example.org",
      "ewa.pokazowa@example.org"
    )
    expect(sweep_today).to include(["jan.testowy@example.org", "Your library book is due back on Saturday, 23 January 2027"])
  end
end
