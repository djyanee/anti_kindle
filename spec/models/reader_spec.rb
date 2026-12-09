# frozen_string_literal: true

require "rails_helper"

RSpec.describe Reader, type: :model do
  subject(:reader) { build(:reader) }

  it { is_expected.to normalize(:card_number, :name).from("  Nowak, Anna ").to("Nowak, Anna") }
  it { is_expected.to normalize(:name).from("Żółć-Nowak,  Anna").to("Żółć-Nowak,  Anna") }
  it { is_expected.to normalize(:email).from("  Anna.Nowak@Example.ORG ").to("anna.nowak@example.org") }

  describe "name" do
    it { is_expected.to validate_presence_of(:name) }
    it { is_expected.to validate_length_of(:name).is_at_most(255) }

    it "counts the 255 characters after trimming, so surrounding spaces do not count" do
      reader = build(:reader, name: "  #{"a" * 255}  ")
      reader.validate

      expect(reader.errors).not_to be_of_kind(:name, :too_long)
    end
  end

  describe "card number" do
    it { is_expected.to validate_presence_of(:card_number) }
    it { is_expected.to validate_uniqueness_of(:card_number).ignoring_case_sensitivity }

    it { is_expected.to allow_values("000123", "000000", "999999", " 000123 ").for(:card_number) }

    # Never padded: it must be exactly the six digits on the card.
    ["123", "0001230", "abcdef", "000 123", "０００１２３"].each do |text|
      it { is_expected.not_to allow_value(text).for(:card_number).with_message(:invalid) }
    end

    it "reports only that it is missing when it is missing" do
      reader = build(:reader, card_number: "")

      expect(reader).not_to be_valid
      expect(reader.errors.details[:card_number]).to eq([{ error: :blank }])
    end
  end

  describe "email" do
    it { is_expected.to validate_presence_of(:email) }

    it { is_expected.to allow_values("anna@example.org", "a.nowak+books@lib.example.org").for(:email) }

    ["anna", "anna@", "@example.org", "anna nowak@example.org"].each do |text|
      it { is_expected.not_to allow_value(text).for(:email).with_message(:invalid) }
    end

    it "is taken when another reader has it in other capitals" do
      create(:reader, email: "anna@example.org")
      reader = build(:reader, email: "Anna@Example.org")

      expect(reader).not_to be_valid
      expect(reader.errors.details[:email]).to eq([{ error: :taken, value: "anna@example.org" }])
    end

    it "reports only that it is missing when it is missing" do
      reader = build(:reader, email: "")

      expect(reader).not_to be_valid
      expect(reader.errors.details[:email]).to eq([{ error: :blank }])
    end
  end
end
