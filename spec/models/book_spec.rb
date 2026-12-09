# frozen_string_literal: true

require "rails_helper"

RSpec.describe Book, type: :model do
  subject(:book) { build(:book) }

  it { is_expected.to normalize(:serial_number, :title, :author).from("  Lalka ").to("Lalka") }
  it { is_expected.to normalize(:title, :author).from("Lalka  tom   pierwszy").to("Lalka  tom   pierwszy") }

  describe "title and author" do
    it { is_expected.to validate_presence_of(:title) }
    it { is_expected.to validate_length_of(:title).is_at_most(255) }

    it { is_expected.to validate_presence_of(:author) }
    it { is_expected.to validate_length_of(:author).is_at_most(255) }

    it "counts the title's 255 characters after trimming, so surrounding spaces do not count" do
      book = build(:book, title: "  #{"a" * 255}  ")
      book.validate

      expect(book.errors).not_to be_of_kind(:title, :too_long)
    end

    it "counts the author's 255 characters after trimming, so surrounding spaces do not count" do
      book = build(:book, author: "  #{"a" * 255}  ")
      book.validate

      expect(book.errors).not_to be_of_kind(:author, :too_long)
    end
  end

  describe "serial number" do
    it { is_expected.to validate_presence_of(:serial_number) }
    it { is_expected.to validate_uniqueness_of(:serial_number).ignoring_case_sensitivity }

    it { is_expected.to allow_values("004512", "000000", "000001", "999999", " 004512 ").for(:serial_number) }

    # Never padded: it must be exactly the six digits printed on the label.
    ["4512", "0045120", "abcdef", "004 512", "００４５１２"].each do |text|
      it { is_expected.not_to allow_value(text).for(:serial_number).with_message(:invalid) }
    end

    it "reports only that it is missing when it is missing" do
      book = build(:book, serial_number: "")

      expect(book).not_to be_valid
      expect(book.errors.details[:serial_number]).to eq([{ error: :blank }])
    end
  end
end
