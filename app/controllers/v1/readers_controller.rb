# frozen_string_literal: true

module V1
  class ReadersController < ApplicationController
    def index
      page, readers = pagy(:offset, ReadersQuery.new(card_number: params[:card_number]).call)

      render json: {
        readers:    ReaderResource.new(readers).to_h,
        pagination: PaginationResource.new(page).to_h
      }
    end
  end
end
