# frozen_string_literal: true

module V1
  class BorrowingsController < ApplicationController
    def create
      borrowing = Books::Borrow.call(borrowing_params)

      if borrowing.persisted?
        render json: BorrowingResource.new(borrowing).serialize, status: :created
      else
        render_invalid borrowing
      end
    end

    private

    def borrowing_params
      params.expect(borrowing: %i(book_id reader_id))
    end
  end
end
