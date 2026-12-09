# frozen_string_literal: true

FactoryBot.define do
  factory :book do
    sequence(:serial_number) { |n| format("%06d", n) }
    title { "Lalka" }
    author { "Prus, Bolesław" }
  end
end
