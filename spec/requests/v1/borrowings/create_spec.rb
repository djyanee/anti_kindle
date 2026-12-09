# frozen_string_literal: true

require "rails_helper"

RSpec.describe "POST /v1/borrowings", type: :request do
  let(:book) { create(:book) }
  let(:reader) { create(:reader, card_number: "000123", name: "Nowak, Anna", email: "anna@example.org") }

  it_behaves_like "an endpoint that takes a JSON body", :post, "/v1/borrowings"

  it "answers 201 with the borrowing, borrowed now and due 30 days after today" do
    travel_to Time.utc(2026, 12, 9, 13, 5, 0)

    post_json "/v1/borrowings", { book_id: book.id, reader_id: reader.id }

    expect(response).to have_http_status(:created)
    expect(json).to eq(
      "id"          => json["id"],
      "book_id"     => book.id,
      "borrowed_at" => "2026-12-09T14:05:00+01:00",
      "due_on"      => "2027-01-08",
      "returned_at" => nil,
      "reader"      => { "id" => reader.id, "card_number" => "000123", "name" => "Nowak, Anna", "email" => "anna@example.org" }
    )
    expect(json["id"]).to be_an(Integer)
    expect(response.headers).not_to have_key("Location")
  end

  it "refuses a borrowing with no book" do
    post_json "/v1/borrowings", { reader_id: reader.id }

    expect(response).to have_http_status(:unprocessable_content)
    expect(json).to eq("errors" => [{ "field" => "book", "code" => "blank", "message" => "must exist" }])
  end

  # The id is in the body, not the URL, so an unknown book is a refusal, not a 404.
  it "refuses a borrowing of a book that does not exist" do
    post_json "/v1/borrowings", { book_id: 999_999_999, reader_id: reader.id }

    expect(response).to have_http_status(:unprocessable_content)
    expect(json).to eq("errors" => [{ "field" => "book", "code" => "blank", "message" => "must exist" }])
  end

  it "refuses a borrowing with no reader" do
    post_json "/v1/borrowings", { book_id: book.id }

    expect(response).to have_http_status(:unprocessable_content)
    expect(json).to eq("errors" => [{ "field" => "reader", "code" => "blank", "message" => "must exist" }])
  end

  it "refuses a borrowing by a reader who does not exist" do
    post_json "/v1/borrowings", { book_id: book.id, reader_id: 999_999_999 }

    expect(response).to have_http_status(:unprocessable_content)
    expect(json).to eq("errors" => [{ "field" => "reader", "code" => "blank", "message" => "must exist" }])
  end

  it "refuses a borrowing of a book that is already borrowed" do
    create(:borrowing, book:)

    post_json "/v1/borrowings", { book_id: book.id, reader_id: reader.id }

    expect(response).to have_http_status(:unprocessable_content)
    expect(json).to eq("errors" => [{ "field" => "book", "code" => "taken", "message" => "has already been taken" }])
  end

  it "lets a book that was borrowed and returned be borrowed again" do
    create(:borrowing, :returned, book:)

    post_json "/v1/borrowings", { book_id: book.id, reader_id: reader.id }

    expect(response).to have_http_status(:created)
  end

  # Both borrows pass validation before either is saved, so only the partial unique index stops the second.
  it "refuses the second of two simultaneous borrowings of one book" do
    create(:borrowing, book:)
    duplicate = build(:borrowing, book:, reader:)

    allow(duplicate).to receive(:valid?).and_return(true)
    allow(Borrowing).to receive(:new).and_return(duplicate)

    post_json "/v1/borrowings", { book_id: book.id, reader_id: reader.id }

    expect(response).to have_http_status(:unprocessable_content)
    expect(json).to eq("errors" => [{ "field" => "book", "code" => "taken", "message" => "has already been taken" }])
  end

  it "answers 400 when the body has no borrowing" do
    post_json "/v1/borrowings", {}

    expect(response).to have_http_status(:bad_request)
  end

  it "records the borrowing now, ignoring any time sent with it" do
    travel_to Time.utc(2026, 12, 9, 13, 5, 0)

    post_json "/v1/borrowings", { book_id: book.id, reader_id: reader.id, borrowed_at: "2026-11-01T10:00:00+01:00" }

    expect(response).to have_http_status(:created)
    expect(json["borrowed_at"]).to eq("2026-12-09T14:05:00+01:00")
  end

  describe "the library's dates, in Wrocław's time zone" do
    it "counts a book borrowed just after midnight in Wrocław as borrowed that day" do
      travel_to Time.utc(2026, 12, 31, 23, 30, 0)

      post_json "/v1/borrowings", { book_id: book.id, reader_id: reader.id }

      expect(json["borrowed_at"]).to eq("2027-01-01T00:30:00+01:00")
      expect(json["due_on"]).to eq("2027-01-31")
    end

    # Warsaw moves to summer time on 28 March 2027. Thirty calendar days, not 720 hours, which would end on the 27th.
    it "is due 30 calendar days later across the change to summer time" do
      travel_to Time.utc(2027, 3, 27, 22, 30, 0)

      post_json "/v1/borrowings", { book_id: book.id, reader_id: reader.id }

      expect(json["borrowed_at"]).to eq("2027-03-27T23:30:00+01:00")
      expect(json["due_on"]).to eq("2027-04-26")
    end
  end
end
