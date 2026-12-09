# frozen_string_literal: true

# Times are rendered here, not left to the JSON encoder: ISO 8601 with seconds and the library's offset,
# such as 2026-12-09T14:05:00+01:00. The due date is a Warsaw calendar day, such as 2027-01-08.
class BorrowingResource
  include Alba::Resource

  attributes :id, :book_id
  attribute(:borrowed_at) { it.borrowed_at.in_time_zone.iso8601 }
  attribute(:due_on) { it.due_on.iso8601 }
  attribute(:returned_at) { it.returned_at&.in_time_zone&.iso8601 }
  one :reader, resource: ReaderResource
end
