# frozen_string_literal: true

module V1
  module Borrowings
    class ReturnsController < ApplicationController
      def create
        borrowing = Books::Return.call(Borrowing.find(params[:borrowing_id]))

        if borrowing.errors.empty?
          render json: BorrowingResource.new(borrowing).serialize
        else
          render_invalid borrowing
        end
      end
    end
  end
end
