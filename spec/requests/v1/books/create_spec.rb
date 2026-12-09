# frozen_string_literal: true

require "rails_helper"

RSpec.describe "POST /v1/books", type: :request do
  it_behaves_like "an endpoint that takes a JSON body", :post, "/v1/books"

  it "answers 201 with the book" do
    post_json "/v1/books", { serial_number: "004512", title: "Lalka", author: "Prus, Bolesław" }

    expect(response).to have_http_status(:created)
    expect(json).to include(
      "serial_number" => "004512",
      "title"         => "Lalka",
      "author"        => "Prus, Bolesław",
      "status"        => "available"
    )
    expect(json["id"]).to be_an(Integer)
    expect(response.headers).not_to have_key("Location")
  end

  it "answers 422 naming each field that breaks a rule" do
    post_json "/v1/books", { serial_number: "004512", title: "   ", author: "Prus, Bolesław" }

    expect(response).to have_http_status(:unprocessable_content)
    expect(response.media_type).to eq("application/json")
    expect(json).to eq("errors" => [{ "field" => "title", "code" => "blank", "message" => "can't be blank" }])
  end

  it "answers 422 listing every rule broken when several fields are wrong" do
    post_json "/v1/books", { serial_number: "4512", title: "", author: "a" * 256 }

    expect(response).to have_http_status(:unprocessable_content)
    expect(json["errors"]).to contain_exactly(
      { "field" => "serial_number", "code" => "invalid", "message" => "is invalid" },
      { "field" => "title", "code" => "blank", "message" => "can't be blank" },
      { "field" => "author", "code" => "too_long", "message" => "is too long (maximum is 255 characters)" }
    )
  end

  it "reports a serial number that is not six digits with Rails' code for it" do
    post_json "/v1/books", { serial_number: "4512", title: "Lalka", author: "Prus, Bolesław" }

    expect(json["errors"]).to eq([{ "field" => "serial_number", "code" => "invalid", "message" => "is invalid" }])
  end

  it "reports a title sent as a list as missing" do
    post_json "/v1/books", { serial_number: "004512", title: ["Lalka"], author: "Prus, Bolesław" }

    expect(response).to have_http_status(:unprocessable_content)
    expect(json["errors"]).to eq([{ "field" => "title", "code" => "blank", "message" => "can't be blank" }])
  end

  it "refuses a serial number another book already has" do
    create(:book, serial_number: "004512")

    post_json "/v1/books", { serial_number: "004512", title: "Lalka", author: "Prus, Bolesław" }

    expect(response).to have_http_status(:unprocessable_content)
    expect(json["errors"]).to eq([{ "field" => "serial_number", "code" => "taken", "message" => "has already been taken" }])
  end

  # Both adds pass validation before either is saved, so only the unique index stops the second.
  it "refuses the second of two simultaneous adds of one serial number" do
    existing_book = create(:book, serial_number: "004512")
    duplicate = build(:book, serial_number: existing_book.serial_number)

    allow(duplicate).to receive(:valid?).and_return(true)
    allow(Book).to receive(:new).and_return(duplicate)

    post_json "/v1/books", { serial_number: "004512", title: "Lalka", author: "Prus, Bolesław" }

    expect(response).to have_http_status(:unprocessable_content)
    expect(json["errors"]).to eq([{ "field" => "serial_number", "code" => "taken", "message" => "has already been taken" }])
  end

  it "keeps only the known fields and ignores the rest" do
    post_json "/v1/books", { serial_number: "004512", title: "Lalka", author: "Prus, Bolesław", status: "borrowed", id: 999_999_999 }

    expect(response).to have_http_status(:created)
    expect(json["status"]).to eq("available")
    expect(json["id"]).not_to eq(999_999_999)
  end

  it "answers 400 when the body has no book" do
    post_json "/v1/books", {}

    expect(response).to have_http_status(:bad_request)
  end
end
