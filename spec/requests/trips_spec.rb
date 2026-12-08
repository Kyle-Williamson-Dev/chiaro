require "rails_helper"

RSpec.describe "Travel dates", type: :request do
  let(:model)         { User.create!(email: "t-m@example.com", password: "password123", approval_status: :approved, role: :model) }
  let(:model2)        { User.create!(email: "t-m2@example.com", password: "password123", approval_status: :approved, role: :model) }
  let(:photographer)  { User.create!(email: "t-p@example.com", password: "password123", approval_status: :approved, role: :photographer) }
  let(:photographer2) { User.create!(email: "t-p2@example.com", password: "password123", approval_status: :approved, role: :photographer) }

  def trip_for(user, metro: "Denver, CO", from: 10, to: 14)
    Trip.create!(user: user, metro: metro, starts_on: Date.current + from, ends_on: Date.current + to)
  end

  before { photographer.profile.update!(metro: "Denver, CO") }

  it "lets a member add a trip" do
    sign_in model
    post trips_path, params: { trip: { metro: "Denver, CO", starts_on: (Date.current + 10).iso8601,
                                       ends_on: (Date.current + 14).iso8601, note: "Studio and outdoor" } }
    expect(Trip.where(user: model).count).to eq(1)
  end

  it "rejects cities not on the list and backwards dates" do
    sign_in model
    post trips_path, params: { trip: { metro: "Atlantis", starts_on: (Date.current + 10).iso8601,
                                       ends_on: (Date.current + 14).iso8601 } }
    post trips_path, params: { trip: { metro: "Denver, CO", starts_on: (Date.current + 14).iso8601,
                                       ends_on: (Date.current + 10).iso8601 } }
    expect(Trip.count).to eq(0)
  end

  it "shows each role the other role's trips" do
    model_trip = trip_for(model)
    photographer_trip = trip_for(photographer2)

    expect(Trip.for_viewer(photographer)).to include(model_trip)
    expect(Trip.for_viewer(photographer)).not_to include(photographer_trip)
    expect(Trip.for_viewer(model2)).to include(photographer_trip)
  end

  it "drops trips once they're over" do
    trip = trip_for(model)
    trip.update_columns(starts_on: Date.current - 10, ends_on: Date.current - 5)
    expect(Trip.for_viewer(photographer)).not_to include(trip)
  end

  it "puts new trips to your city in your inbox until you look" do
    trip_for(model)
    trip_for(model2, metro: "Seattle, WA")
    expect(Inbox.new(photographer).trips_to_my_city.count).to eq(1)

    sign_in photographer
    get trips_path
    expect(Inbox.new(photographer.reload).trips_to_my_city.count).to eq(0)
  end

  it "only lets you remove your own trips" do
    trip = trip_for(model)
    sign_in photographer
    delete trip_path(trip)
    expect(Trip.exists?(trip.id)).to be true

    sign_in model
    delete trip_path(trip)
    expect(Trip.exists?(trip.id)).to be false
  end
end