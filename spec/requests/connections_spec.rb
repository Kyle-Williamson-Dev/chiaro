require "rails_helper"

RSpec.describe "Connections", type: :request do
  let(:model)        { User.create!(email: "c-m@example.com", password: "password123", approval_status: :approved, role: :model) }
  let(:photographer) { User.create!(email: "c-p@example.com", password: "password123", approval_status: :approved, role: :photographer) }
  let(:other_model)  { User.create!(email: "c-m2@example.com", password: "password123", approval_status: :approved, role: :model) }

  it "lets a photographer request and a model accept" do
    sign_in photographer
    post connections_path(user_id: model.id)
    sign_out photographer

    connection = Connection.last
    sign_in model
    post accept_connection_path(connection)
    expect(model.connected_with?(photographer)).to be true
  end

  it "won't connect two models" do
    sign_in model
    expect { post connections_path(user_id: other_model.id) }.not_to change(Connection, :count)
  end

  it "won't let the requester accept their own request" do
    sign_in photographer
    post connections_path(user_id: model.id)
    post accept_connection_path(Connection.last)
    expect(Connection.last).to be_pending
  end

  it "keeps a declined requester from asking again" do
    Connection.create!(requester: photographer, recipient: model, status: :declined)
    sign_in photographer
    expect { post connections_path(user_id: model.id) }.not_to change(Connection, :count)
  end

  it "lets either side remove an accepted connection" do
    connection = Connection.create!(requester: photographer, recipient: model, status: :accepted)
    sign_in model
    delete connection_path(connection)
    expect(model.connected_with?(photographer)).to be false
  end
end