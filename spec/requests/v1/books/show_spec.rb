# frozen_string_literal: true

require "rails_helper"

RSpec.describe "GET /v1/books/:id", type: :request do
  it "answers 200 with the book found under the id it was added with" do
    post_json "/v1/books", { serial_number: "004512", title: "Lalka", author: "Prus, Bolesław" }
    id = json["id"]

    get "/v1/books/#{id}"

    expect(response).to have_http_status(:ok)
    expect(json.keys).to contain_exactly("id", "serial_number", "title", "author", "status")
    expect(json).to include("serial_number" => "004512", "status" => "available")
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
