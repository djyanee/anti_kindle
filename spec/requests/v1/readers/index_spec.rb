# frozen_string_literal: true

require "rails_helper"

RSpec.describe "GET /v1/readers", type: :request do
  it "answers the first page of readers, by id, with the paging data" do
    readers = create_list(:reader, 21) # rubocop:disable FactoryBot/ExcessiveCreateList

    get "/v1/readers"

    expect(response).to have_http_status(:ok)
    expect(json["readers"].pluck("id")).to eq(readers.first(20).map(&:id))
    expect(json["readers"].first).to eq(
      "id"          => readers.first.id,
      "card_number" => readers.first.card_number,
      "name"        => readers.first.name,
      "email"       => readers.first.email
    )
    expect(json["pagination"]).to eq(
      "page" => 1, "limit" => 20, "count" => 21, "pages" => 2, "previous" => nil, "next" => 2
    )
  end

  it "finds the one reader with an exact library card number" do
    create(:reader, card_number: "000123")
    create(:reader, card_number: "000124")

    get "/v1/readers", params: { card_number: "000123" }

    expect(json["readers"].pluck("card_number")).to eq(["000123"])
    expect(json["pagination"]).to include("count" => 1)
  end

  it "ignores spaces around the library card number searched for" do
    create(:reader, card_number: "000123")

    get "/v1/readers", params: { card_number: " 000123  " }

    expect(json["readers"].pluck("card_number")).to eq(["000123"])
  end

  it "finds nothing for a library card number no reader has, however it is written" do
    create(:reader, card_number: "000123")

    ["123", "", "000124", "abc"].each do |card_number|
      get "/v1/readers", params: { card_number: }

      expect(response).to have_http_status(:ok)
      expect(json["readers"]).to eq([])
    end
  end
end
