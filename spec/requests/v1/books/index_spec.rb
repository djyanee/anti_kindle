# frozen_string_literal: true

require "rails_helper"

RSpec.describe "GET /v1/books", type: :request do
  # A page holds 20 books, so 41 books make three pages: a first, a middle and a last page of one.
  def add_three_pages
    create_list(:book, 41) # rubocop:disable FactoryBot/ExcessiveCreateList
  end

  it "answers the first page of 20, in the order the books were added, with the paging data" do
    added = add_three_pages

    get "/v1/books"

    expect(response).to have_http_status(:ok)
    expect(json["books"].pluck("serial_number")).to eq(added.first(20).map(&:serial_number))
    expect(json["books"].first.keys).to contain_exactly("id", "serial_number", "title", "author", "status")
    expect(json["pagination"]).to eq(
      "page" => 1, "limit" => 20, "count" => 41, "pages" => 3, "previous" => nil, "next" => 2
    )
  end

  it "answers a middle page with both a previous and a next page" do
    added = add_three_pages

    get "/v1/books", params: { page: 2 }

    expect(json["books"].pluck("serial_number")).to eq(added[20, 20].map(&:serial_number))
    expect(json["pagination"]).to eq(
      "page" => 2, "limit" => 20, "count" => 41, "pages" => 3, "previous" => 1, "next" => 3
    )
  end

  it "answers the last page with no next page" do
    added = add_three_pages

    get "/v1/books", params: { page: 3 }

    expect(json["books"].pluck("serial_number")).to eq([added.last.serial_number])
    expect(json["pagination"]).to eq(
      "page" => 3, "limit" => 20, "count" => 41, "pages" => 3, "previous" => 2, "next" => nil
    )
  end

  it "answers a page past the end as empty, pointing back to the last page" do
    add_three_pages

    get "/v1/books", params: { page: 9 }

    expect(response).to have_http_status(:ok)
    expect(json["books"]).to eq([])
    expect(json["pagination"]).to eq(
      "page" => 9, "limit" => 20, "count" => 41, "pages" => 3, "previous" => 3, "next" => nil
    )
  end

  it "reads a page that is not a positive number as the first page" do
    create_list(:book, 2)

    %w(abc 0 -3).each do |page|
      get "/v1/books", params: { page: }

      expect(json["books"].size).to eq(2)
      expect(json["pagination"]).to include("page" => 1)
    end
  end

  it "answers an empty library as one empty page" do
    get "/v1/books"

    expect(json).to eq(
      "books"      => [],
      "pagination" => { "page" => 1, "limit" => 20, "count" => 0, "pages" => 1, "previous" => nil, "next" => nil }
    )
  end

  it "finds the one book with an exact serial number" do
    create(:book, serial_number: "004512")
    create(:book, serial_number: "004513")

    get "/v1/books", params: { serial_number: "004512" }

    expect(json["books"].pluck("serial_number")).to eq(["004512"])
    expect(json["pagination"]).to include("count" => 1)
  end

  it "lists the books in the order they were added, not by serial number" do
    %w(000003 000001 000002).each { |serial_number| create(:book, serial_number:) }

    get "/v1/books"

    expect(json["books"].pluck("serial_number")).to eq(%w(000003 000001 000002))
  end

  it "finds nothing for a serial number no book has, however it is written" do
    create(:book, serial_number: "004512")

    ["4512", "", "00451", "abc"].each do |serial_number|
      get "/v1/books", params: { serial_number: }

      expect(response).to have_http_status(:ok)
      expect(json["books"]).to eq([])
    end
  end

  it "shows a book with an open borrowing as borrowed, and one never borrowed or returned as available" do
    never_borrowed = create(:book)
    borrowed = create(:borrowing).book
    returned = create(:borrowing, :returned).book

    get "/v1/books"

    expect(json["books"].to_h { [it["id"], it["status"]] }).to eq(
      never_borrowed.id => "available",
      borrowed.id       => "borrowed",
      returned.id       => "available"
    )
  end
end
