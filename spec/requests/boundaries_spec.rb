require "rails_helper"

RSpec.describe "Boundaries", type: :request do
  let(:model)        { User.create!(email: "bd-m@example.com", password: "password123", approval_status: :approved, role: :model) }
  let(:photographer) { User.create!(email: "bd-p@example.com", password: "password123", approval_status: :approved, role: :photographer) }

  def booking_for(planned)
    Booking.create!(model: model, photographer: photographer, requester: photographer, planned: planned)
  end

  it "lets a model save her boundaries" do
    sign_in model
    patch boundaries_path, params: { boundaries: { "nude" => "yes", "open_poses" => "no", "rope" => "ask" } }
    expect(model.reload.boundaries).to eq("nude" => "yes", "open_poses" => "no", "rope" => "ask")
  end

  it "ignores made-up items and answers" do
    sign_in model
    patch boundaries_path, params: { boundaries: { "nude" => "sure", "skydiving" => "yes" } }
    expect(model.reload.boundaries).to eq({})
  end

  it "only lets models set boundaries" do
    sign_in photographer
    patch boundaries_path, params: { boundaries: { "nude" => "yes" } }
    expect(photographer.reload.boundaries).to eq({})
  end

  it "treats anything unanswered as a no" do
    model.update!(boundaries: { "nude" => "yes", "rope" => "ask" })
    booking = booking_for(%w[nude rope open_poses])
    expect(booking.outside_boundaries).to eq(["open_poses"])
    expect(booking.talk_first).to eq(["rope"])
  end

  it "locks what was agreed when the booking is confirmed" do
    model.update!(boundaries: { "nude" => "yes" })
    booking = booking_for(["nude"])
    booking.confirm!
    model.update!(boundaries: { "nude" => "no" })
    expect(booking.reload.outside_boundaries).to be_empty
  end

  it "lets either person change the plan only while it's a request" do
    booking = booking_for(["nude"])
    sign_in model
    patch plan_booking_path(booking), params: { booking: { planned: ["implied", ""] } }
    expect(booking.reload.planned).to eq(["implied"])

    booking.confirm!
    patch plan_booking_path(booking), params: { booking: { planned: ["nude"] } }
    expect(booking.reload.planned).to eq(["implied"])
  end
end