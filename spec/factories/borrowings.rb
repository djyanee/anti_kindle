# frozen_string_literal: true

FactoryBot.define do
  factory :borrowing do
    book
    reader
    borrowed_at { Time.current }

    trait :returned do
      returned_at { Time.current }
    end
  end
end
