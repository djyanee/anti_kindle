# frozen_string_literal: true

require "rails_helper"

RSpec.describe "POST /v1/borrowings/:id/return", type: :request do
  let(:borrowing) { create(:borrowing, borrowed_at: Time.utc(2026, 12, 1, 9, 0, 0)) }

  # A return needs no body, but a body sent with one must be JSON.
  it_behaves_like "an endpoint that takes a JSON body", :post do
    let(:json_body_path) { "/v1/borrowings/#{borrowing.id}/return" }
  end

  it "answers 200 with the borrowing, returned now" do
    travel_to Time.utc(2026, 12, 9, 13, 5, 0)

    post "/v1/borrowings/#{borrowing.id}/return"

    expect(response).to have_http_status(:ok)
    expect(json).to include(
      "id"          => borrowing.id,
      "book_id"     => borrowing.book_id,
      "borrowed_at" => "2026-12-01T10:00:00+01:00",
      "due_on"      => "2026-12-31",
      "returned_at" => "2026-12-09T14:05:00+01:00"
    )
  end

  it "answers 404 when no borrowing has the id" do
    post "/v1/borrowings/999999999/return"

    expect(response).to have_http_status(:not_found)
  end

  it "refuses a second return of the same borrowing" do
    travel_to Time.utc(2026, 12, 9, 13, 5, 0)
    post "/v1/borrowings/#{borrowing.id}/return"

    travel_to Time.utc(2026, 12, 10, 8, 0, 0)
    post "/v1/borrowings/#{borrowing.id}/return"

    expect(response).to have_http_status(:unprocessable_content)
    expect(json).to eq(
      "errors" => [{ "field" => "returned_at", "code" => "already_returned", "message" => "has already been returned" }]
    )
  end

  it "never ends a later borrowing of the same book" do
    post "/v1/borrowings/#{borrowing.id}/return"
    later_borrowing = create(:borrowing, book: borrowing.book)

    post "/v1/borrowings/#{borrowing.id}/return"

    expect(response).to have_http_status(:unprocessable_content)
    post "/v1/borrowings/#{later_borrowing.id}/return"
    expect(response).to have_http_status(:ok)
  end

  # Rails' test session gives every POST a form Content-Type, so this request goes to the app through
  # rack-test directly, as curl sends it: no body and no Content-Type.
  it "takes a bare request, with no body and no Content-Type" do
    session = Rack::Test::Session.new(Rails.application)

    session.request("/v1/borrowings/#{borrowing.id}/return", method: "POST", input: "")

    expect(session.last_request.content_type).to be_nil
    expect(session.last_response.status).to eq(200)
  end

  # Warsaw moves to summer time on 28 March 2027.
  it "shows a return after the change to summer time with the summer offset" do
    march_borrowing = create(:borrowing, borrowed_at: Time.utc(2027, 3, 27, 22, 30, 0))
    travel_to Time.utc(2027, 4, 2, 10, 0, 0)

    post "/v1/borrowings/#{march_borrowing.id}/return"

    expect(json).to include(
      "borrowed_at" => "2027-03-27T23:30:00+01:00",
      "due_on"      => "2027-04-26",
      "returned_at" => "2027-04-02T12:00:00+02:00"
    )
  end
end
