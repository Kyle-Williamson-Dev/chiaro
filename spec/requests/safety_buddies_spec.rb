require "rails_helper"

RSpec.describe "Safety buddies and chaperones", type: :request do
  let(:model)        { User.create!(email: "sb-m@example.com", password: "password123", approval_status: :approved, role: :model) }
  let(:photographer) { User.create!(email: "sb-p@example.com", password: "password123", approval_status: :approved, role: :photographer) }
  let(:booking) do
    Booking.create!(model: model, photographer: photographer, requester: photographer,
                    starts_at: 2.days.from_now, ends_at: 2.days.from_now + 3.hours,
                    location: "Studio 9, 123 Light St").tap(&:confirm!)
  end

  def add_buddy(consent: "1")
    sign_in model
    post booking_safety_buddy_path(booking),
         params: { safety_buddy: { name: "Sam", contact: "555-0100", consent: consent } }
  end

  it "shares the session with a buddy through a private link, no login needed" do
    add_buddy
    token = SafetyBuddy.last.token
    sign_out model

    get safety_check_path(token)
    expect(response.body).to include("Studio 9, 123 Light St")
  end

  it "requires the buddy's consent" do
    expect { add_buddy(consent: "0") }.not_to change(SafetyBuddy, :count)
  end

  it "never shows the buddy's details to the other person" do
    add_buddy
    sign_in photographer
    get booking_path(booking)
    expect(response.body).not_to include("555-0100")
    expect(response.body).to include("The other person has a safety contact")
  end

  it "warns the buddy when the check-in is overdue, and clears once checked in" do
    add_buddy
    buddy = SafetyBuddy.last
    booking.update_columns(starts_at: 4.hours.ago, ends_at: 1.hour.ago)

    get safety_check_path(buddy.token)
    expect(response.body).to include("hasn't checked in yet")

    post check_in_booking_safety_buddy_path(booking)
    get safety_check_path(buddy.token)
    expect(response.body).to include("checked in safe")
  end

  it "expires the link a day after the session" do
    add_buddy
    booking.update_columns(starts_at: 3.days.ago, ends_at: 3.days.ago + 3.hours)
    get safety_check_path(SafetyBuddy.last.token)
    expect(response).to have_http_status(:not_found)
  end

  it "deletes expired buddies on schedule" do
    add_buddy
    booking.update_columns(starts_at: 3.days.ago, ends_at: 3.days.ago + 3.hours)
    expect { PurgeSafetyBuddiesJob.perform_now }.to change(SafetyBuddy, :count).by(-1)
  end

  it "lets the model add a chaperone and the photographer acknowledge it" do
    sign_in model
    patch chaperone_booking_path(booking), params: { chaperone: "1", chaperone_name: "Jess" }
    expect(booking.reload).to be_chaperone

    sign_in photographer
    post acknowledge_chaperone_booking_path(booking)
    expect(booking.reload.chaperone_acknowledged_at).to be_present
  end

  it "won't let the photographer set a chaperone" do
    sign_in photographer
    patch chaperone_booking_path(booking), params: { chaperone: "1" }
    expect(booking.reload).not_to be_chaperone
  end
end