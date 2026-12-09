# frozen_string_literal: true

require "rails_helper"

RSpec.describe "GET /v1/books/:id", type: :request do
  it "answers 200 with the book found under the id it was added with" do
    post_json "/v1/books", { serial_number: "004512", title: "Lalka", author: "Prus, Bolesław" }
    id = json["id"]

    get "/v1/books/#{id}"

    expect(response).to have_http_status(:ok)
    expect(json.keys).to contain_exactly("id", "serial_number", "title", "author", "status", "borrowing")
    expect(json).to include("serial_number" => "004512", "status" => "available")
  end

  it "shows an available book with no borrowing" do
    book = create(:borrowing, :returned).book

    get "/v1/books/#{book.id}"

    expect(json).to include("status" => "available", "borrowing" => nil)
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
