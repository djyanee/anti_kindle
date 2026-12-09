# frozen_string_literal: true

# For every endpoint that takes a request body: the API accepts only JSON.
#   it_behaves_like "an endpoint that takes a JSON body", :post, "/v1/books"
RSpec.shared_examples "an endpoint that takes a JSON body" do |method, path|
  it "answers 415 when the body is sent as a form instead of JSON" do
    public_send(method, path, params: { title: "Lalka" })

    expect(response).to have_http_status(:unsupported_media_type)
  end

  it "answers 415 when the body is not JSON" do
    public_send(method, path, params: "Lalka", headers: { "Content-Type" => "text/plain" })

    expect(response).to have_http_status(:unsupported_media_type)
  end

  it "answers 400 when the body is not valid JSON" do
    public_send(method, path, params: '{"title": ', headers: { "Content-Type" => "application/json" })

    expect(response).to have_http_status(:bad_request)
  end

  it "takes JSON with a charset as JSON" do
    public_send(method, path, params: "{}", headers: { "Content-Type" => "application/json; charset=utf-8" })

    expect(response).not_to have_http_status(:unsupported_media_type)
  end
end
