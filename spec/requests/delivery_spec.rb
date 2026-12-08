require "rails_helper"

RSpec.describe "Photo delivery", type: :request do
  let(:model)        { User.create!(email: "d-m@example.com", password: "password123", approval_status: :approved, role: :model) }
  let(:photographer) { User.create!(email: "d-p@example.com", password: "password123", approval_status: :approved, role: :photographer) }
  let(:booking) do
    Booking.create!(model: model, photographer: photographer, requester: photographer,
                    starts_at: 2.days.from_now, ends_at: 2.days.from_now + 3.hours,
                    location: "Studio 9").tap(&:confirm!)
  end

  def shoot_happened
    booking.update_columns(starts_at: 2.days.ago, ends_at: 2.days.ago + 3.hours)
  end

  def deliver
    sign_in photographer
    post deliver_booking_path(booking), params: { gallery_url: "https://example.com/gallery" }
  end

  it "sets the due date three weeks after the shoot when confirmed" do
    expect(booking.delivery_due_on).to eq(booking.local_ends_at.to_date + 3.weeks)
  end

  it "lets the photographer deliver with a gallery link, and asks the model if it was on time" do
    shoot_happened
    deliver
    expect(booking.reload).to be_delivered
    expect(Inbox.new(model).photos_delivered).to include(booking)

    sign_in model
    get booking_path(booking)
    expect(response.body).to include("https://example.com/gallery")
    expect(response.body).to include("Did you get your photos on time?")

    post rate_delivery_booking_path(booking), params: { on_time: "1" }
    expect(booking.reload.model_on_time).to be true
    expect(Inbox.new(model).photos_delivered).not_to include(booking)
  end

  it "only lets the model answer, and only once" do
    shoot_happened
    deliver
    post rate_delivery_booking_path(booking), params: { on_time: "0" }
    expect(booking.reload.model_on_time).to be_nil

    sign_in model
    post rate_delivery_booking_path(booking), params: { on_time: "0" }
    post rate_delivery_booking_path(booking), params: { on_time: "1" }
    expect(booking.reload.model_on_time).to be false
  end

  it "only accepts web links" do
    shoot_happened
    sign_in photographer
    post deliver_booking_path(booking), params: { gallery_url: "javascript:alert(1)" }
    expect(booking.reload).not_to be_delivered
  end

  it "won't let the model mark photos delivered" do
    shoot_happened
    sign_in model
    post deliver_booking_path(booking), params: { gallery_url: "https://example.com/gallery" }
    expect(booking.reload).not_to be_delivered
  end

  it "reminds the photographer when photos are due soon or late" do
    booking.update_columns(delivery_due_on: Date.current + 10)
    expect(Inbox.new(photographer).deliveries_due).not_to include(booking)

    booking.update_columns(delivery_due_on: Date.current + 2)
    expect(Inbox.new(photographer).deliveries_due).to include(booking)

    booking.update_columns(delivery_due_on: Date.current - 1)
    expect(Inbox.new(photographer).deliveries_due).to include(booking)
  end

  it "lets the photographer move the due date" do
    sign_in photographer
    new_date = booking.delivery_due_on + 7
    patch delivery_date_booking_path(booking), params: { delivery_due_on: new_date.iso8601 }
    expect(booking.reload.delivery_due_on).to eq(new_date)
  end
end