# frozen_string_literal: true

Rails.application.routes.draw do
  # Define your application routes per the DSL in https://guides.rubyonrails.org/routing.html

  # Reveal health status on /up that returns 200 if the app boots with no exceptions, otherwise 500.
  # Can be used by load balancers and uptime monitors to verify that the app is live.
  get "up" => "rails/health#show", as: :rails_health_check

  # JSON is the format of every response, whatever the request's Accept header says, so Rails'
  # own error responses (a missing record, a missing parameter) answer in JSON too.
  namespace :v1, defaults: { format: :json } do
    resources :books, only: %i(index show create destroy)
    resources :readers, only: :index
    resources :borrowings, only: :create do
      # The return is addressed by the borrowing, so a stale or repeated return can never end a later
      # borrowing of the same book.
      resource :return, only: :create, module: :borrowings
    end
  end
end
