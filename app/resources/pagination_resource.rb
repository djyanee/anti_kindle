# frozen_string_literal: true

# The paging data of a list response, from a Pagy object. `previous` and `next` are null when there is none.
class PaginationResource
  include Alba::Resource

  attributes :page, :limit, :count, :pages, :previous, :next
end
