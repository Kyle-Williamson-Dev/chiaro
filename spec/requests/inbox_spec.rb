require "rails_helper"

RSpec.describe "Inbox", type: :request do
  let(:model)        { User.create!(email: "in-m@example.com", password: "password123", approval_status: :approved, role: :model) }
  let(:photographer) { User.create!(email: "in-p@example.com", password: "password123", approval_status: :approved, role: :photographer) }

  it "says you're caught up when nothing is waiting" do
    sign_in model
    get inbox_path
    expect(response.body).to include("You're all caught up.")
  end

  it "lists a connection request for the person who received it" do
    Connection.create!(requester: photographer, recipient: model)
    sign_in model
    get inbox_path
    expect(response.body).to include("Connection requests")
    expect(Inbox.new(model).count).to eq(1)
  end

  it "shows a booking request to the other party, not the requester" do
    Booking.create!(model: model, photographer: photographer, requester: photographer)
    expect(Inbox.new(model).booking_requests.count).to eq(1)
    expect(Inbox.new(photographer).booking_requests.count).to eq(0)
  end

  it "lists feedback you owe" do
    booking = Booking.create!(model: model, photographer: photographer, requester: model)
    booking.confirm!
    booking.complete!
    sign_in model
    get inbox_path
    expect(response.body).to include("Feedback you owe")
  end
end