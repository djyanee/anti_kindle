# frozen_string_literal: true

FactoryBot.define do
  factory :reader do
    sequence(:card_number) { |n| format("%06d", n) }
    name { "Nowak, Anna" }
    sequence(:email) { |n| "reader#{n}@example.org" }
  end
end
