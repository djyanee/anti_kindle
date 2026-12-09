# frozen_string_literal: true

module V1
  class BooksController < ApplicationController
    def index
      page, books = pagy(:offset, BooksQuery.new(serial_number: params[:serial_number]).call)

      render json: {
        books:      BookResource.new(books).to_h,
        pagination: PaginationResource.new(page).to_h
      }
    end

    def show
      book = Book.includes(open_borrowing: :reader).find(params[:id])

      render json: BookDetailsResource.new(book).serialize
    end

    def create
      book = Books::Add.call(book_params)

      if book.persisted?
        render json: BookResource.new(book).serialize, status: :created
      else
        render_invalid book
      end
    end

    def destroy
      find_book.destroy!

      head :no_content
    end

    private

    def find_book
      Book.find(params[:id])
    end

    def book_params
      params.expect(book: %i(serial_number title author))
    end
  end
end
