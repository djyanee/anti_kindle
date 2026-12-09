# frozen_string_literal: true

require "rails_helper"

RSpec.describe "GET /v1/books/:id", type: :request do
  it "answers 200 with the book found under the id it was added with" do
    post_json "/v1/books", { serial_number: "004512", title: "Lalka", author: "Prus, Bolesław" }
    id = json["id"]

    get "/v1/books/#{id}"

    expect(response).to have_http_status(:ok)
    expect(json.keys).to contain_exactly("id", "serial_number", "title", "author", "status", "borrowing", "borrowing_history")
    expect(json).to include("serial_number" => "004512", "status" => "available")
  end

  it "shows a book never borrowed with no borrowing and an empty history" do
    book = create(:book)

    get "/v1/books/#{book.id}"

    expect(json).to include("status" => "available", "borrowing" => nil, "borrowing_history" => [])
  end

  it "shows a book whose borrowings are all returned as available, with no borrowing and its whole history" do
    book = create(:book)
    older = travel_to(Time.utc(2026, 9, 1, 9, 0, 0)) { create(:borrowing, :returned, book:) }
    newer = travel_to(Time.utc(2026, 11, 1, 9, 0, 0)) { create(:borrowing, :returned, book:) }

    get "/v1/books/#{book.id}"

    expect(json).to include("status" => "available", "borrowing" => nil)
    expect(json["borrowing_history"].pluck("id")).to eq([newer.id, older.id])
    expect(json["borrowing_history"].pluck("returned_at")).to all(be_present)
  end

  it "never shows the borrowings of other books in a book's history" do
    book = create(:book)
    own = create(:borrowing, :returned, book:)
    create(:borrowing, :returned)
    create(:borrowing)

    get "/v1/books/#{book.id}"

    expect(json["borrowing_history"].pluck("id")).to eq([own.id])
  end

  it "shows a borrowed book with when it was borrowed, when it is due and by whom" do
    reader = create(:reader, card_number: "000123", name: "Nowak, Anna", email: "anna@example.org")
    borrowing = create(:borrowing, reader:, borrowed_at: Time.utc(2026, 12, 9, 13, 5, 0))

    get "/v1/books/#{borrowing.book_id}"

    expect(json).to include(
      "status"    => "borrowed",
      "borrowing" => {
        "id"          => borrowing.id,
        "book_id"     => borrowing.book_id,
        "borrowed_at" => "2026-12-09T14:05:00+01:00",
        "due_on"      => "2027-01-08",
        "returned_at" => nil,
        "reader"      => { "id" => reader.id, "card_number" => "000123", "name" => "Nowak, Anna", "email" => "anna@example.org" }
      }
    )
  end

  it "shows a borrowed book with its whole history, newest first, the open borrowing first and also on its own" do
    book = create(:book)
    first_reader = create(:reader, card_number: "000201", name: "Kowalski, Jan", email: "jan@example.org")
    second_reader = create(:reader, card_number: "000202", name: "Wiśniewska, Ewa", email: "ewa@example.org")
    third_reader = create(:reader, card_number: "000203", name: "Lewandowski, Piotr", email: "piotr@example.org")
    oldest = travel_to(Time.utc(2026, 8, 3, 8, 0, 0)) { create(:borrowing, book:, reader: first_reader) }
    travel_to(Time.utc(2026, 8, 20, 15, 30, 0)) { oldest.update!(returned_at: Time.current) }
    middle = travel_to(Time.utc(2026, 10, 2, 8, 12, 40)) { create(:borrowing, book:, reader: second_reader) }
    travel_to(Time.utc(2026, 10, 28, 15, 30, 5)) { middle.update!(returned_at: Time.current) }
    open = travel_to(Time.utc(2026, 12, 9, 13, 5, 0)) { create(:borrowing, book:, reader: third_reader) }

    get "/v1/books/#{book.id}"

    expect(json["status"]).to eq("borrowed")
    expect(json["borrowing_history"]).to eq(
      [
        {
          "id"          => open.id,
          "book_id"     => book.id,
          "borrowed_at" => "2026-12-09T14:05:00+01:00",
          "due_on"      => "2027-01-08",
          "returned_at" => nil,
          "reader"      => { "id" => third_reader.id, "card_number" => "000203", "name" => "Lewandowski, Piotr", "email" => "piotr@example.org" }
        },
        {
          "id"          => middle.id,
          "book_id"     => book.id,
          "borrowed_at" => "2026-10-02T10:12:40+02:00",
          "due_on"      => "2026-11-01",
          "returned_at" => "2026-10-28T16:30:05+01:00",
          "reader"      => { "id" => second_reader.id, "card_number" => "000202", "name" => "Wiśniewska, Ewa", "email" => "ewa@example.org" }
        },
        {
          "id"          => oldest.id,
          "book_id"     => book.id,
          "borrowed_at" => "2026-08-03T10:00:00+02:00",
          "due_on"      => "2026-09-02",
          "returned_at" => "2026-08-20T17:30:00+02:00",
          "reader"      => { "id" => first_reader.id, "card_number" => "000201", "name" => "Kowalski, Jan", "email" => "jan@example.org" }
        }
      ]
    )
    expect(json["borrowing"]).to eq(json["borrowing_history"].first)
  end

  # The one spec that counts queries, breaking the rule that specs check only what a client can observe.
  # Three queries (the book, its borrowings in order, their readers) is a requirement of chunk 4, and only a
  # count can catch a change that brings back one query per borrowing.
  describe "the number of SQL queries" do
    def queries_run_by_showing(book)
      queries = []
      count_query = lambda do |*, payload|
        queries << payload[:sql] unless payload[:name] == "SCHEMA" || payload[:cached]
      end
      ActiveSupport::Notifications.subscribed(count_query, "sql.active_record") do
        get "/v1/books/#{book.id}"
      end
      expect(response).to have_http_status(:ok)
      queries
    end

    it "is three for a borrowed book however many borrowings, each with its own reader, it has" do
      book = create(:book)
      create_list(:borrowing, 3, :returned, book:)
      create(:borrowing, book:)

      queries = queries_run_by_showing(book)

      expect(queries.size).to eq(3), "expected 3 queries, got #{queries.size}:\n#{queries.join("\n")}"
    end

    it "is three for an available book however many borrowings, each with its own reader, it has" do
      book = create(:book)
      create_list(:borrowing, 3, :returned, book:)

      queries = queries_run_by_showing(book)

      expect(queries.size).to eq(3), "expected 3 queries, got #{queries.size}:\n#{queries.join("\n")}"
    end
  end

  it "answers 404 when no book has the id" do
    get "/v1/books/999999"

    expect(response).to have_http_status(:not_found)
    expect(response.media_type).to eq("application/json")
    expect(json).to eq("status" => 404, "error" => "Not Found")
  end

  it "answers 404 when the id is not a number" do
    get "/v1/books/abc"

    expect(response).to have_http_status(:not_found)
  end
end
