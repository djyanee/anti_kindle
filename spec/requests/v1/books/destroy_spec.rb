# frozen_string_literal: true

require "rails_helper"

RSpec.describe "DELETE /v1/books/:id", type: :request do
  it "answers 204 with no body, after which the book is gone" do
    book = create(:book)

    delete "/v1/books/#{book.id}"

    expect(response).to have_http_status(:no_content)
    expect(response.body).to be_empty

    get "/v1/books/#{book.id}"
    expect(response).to have_http_status(:not_found)
  end

  it "deletes a borrowed book together with its borrowings, so a return of one then answers 404" do
    returned = create(:borrowing, :returned)
    open_borrowing = create(:borrowing, book: returned.book)

    delete "/v1/books/#{returned.book_id}"

    expect(response).to have_http_status(:no_content)
    post "/v1/borrowings/#{open_borrowing.id}/return"
    expect(response).to have_http_status(:not_found)
  end

  it "frees the serial number to be added again" do
    book = create(:book, serial_number: "004512")
    delete "/v1/books/#{book.id}"

    post_json "/v1/books", { serial_number: "004512", title: "Lalka", author: "Prus, Bolesław" }

    expect(response).to have_http_status(:created)
  end

  it "never reaches a newer book added under the deleted book's serial number" do
    old_book = create(:book, serial_number: "004512")
    delete "/v1/books/#{old_book.id}"
    post_json "/v1/books", { serial_number: "004512", title: "Lalka", author: "Prus, Bolesław" }
    new_id = json["id"]

    delete "/v1/books/#{old_book.id}"

    expect(response).to have_http_status(:not_found)
    get "/v1/books/#{new_id}"
    expect(response).to have_http_status(:ok)
  end

  it "answers 404 when no book has the id" do
    delete "/v1/books/999999"

    expect(response).to have_http_status(:not_found)
  end
end
