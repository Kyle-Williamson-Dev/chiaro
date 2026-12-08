require "rails_helper"

RSpec.describe "Connections", type: :request do
  let(:model)        { User.create!(email: "c-m@example.com", password: "password123", approval_status: :approved, role: :model) }
  let(:photographer) { User.create!(email: "c-p@example.com", password: "password123", approval_status: :approved, role: :photographer) }
  let(:other_model)  { User.create!(email: "c-m2@example.com", password: "password123", approval_status: :approved, role: :model) }

  it "lets a photographer request and a model accept" do
    sign_in photographer
    post connections_path(user_id: model.id, pledge: "1")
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
    post connections_path(user_id: model.id, pledge: "1")
    post accept_connection_path(Connection.last)
    expect(Connection.last).to be_pending
  end

  it "keeps a declined requester from asking again" do
    Connection.create!(requester: photographer, recipient: model, status: :declined)
    sign_in photographer
    expect { post connections_path(user_id: model.id, pledge: "1") }.not_to change(Connection, :count)
  end

  it "lets either side remove an accepted connection" do
    connection = Connection.create!(requester: photographer, recipient: model, status: :accepted)
    sign_in model
    delete connection_path(connection)
    expect(model.connected_with?(photographer)).to be false
  end

  describe "boundaries pledge" do
    it "won't let a photographer connect with a model without pledging" do
      sign_in photographer
      expect { post connections_path(user_id: model.id) }.not_to change(Connection, :count)
    end

    it "records when the photographer pledged" do
      sign_in photographer
      post connections_path(user_id: model.id, pledge: "1")
      expect(Connection.last.boundaries_pledged_at).to be_present
    end

    it "makes the photographer pledge before accepting a model's request" do
      sign_in model
      post connections_path(user_id: photographer.id)
      connection = Connection.last
      expect(connection.boundaries_pledged_at).to be_nil
      sign_out model

      sign_in photographer
      post accept_connection_path(connection)
      expect(connection.reload).to be_pending

      post accept_connection_path(connection, pledge: "1")
      expect(connection.reload).to be_accepted
      expect(connection.boundaries_pledged_at).to be_present
    end
  end
end