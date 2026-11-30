require "rails_helper"

RSpec.describe "Workshop feedback", type: :request do
  let(:host)         { User.create!(email: "wf-host@example.com", password: "password123", approval_status: :approved, role: :model) }
  let(:photographer) { User.create!(email: "wf-p@example.com", password: "password123", approval_status: :approved, role: :photographer) }
  let(:outsider)     { User.create!(email: "wf-o@example.com", password: "password123", approval_status: :approved, role: :photographer) }
  let(:workshop) do
    Workshop.create!(host: host, title: "Studio nudes", description: "Small group figure study.",
                     shoot_type: Profile::SHOOT_TYPES.first, starts_at: 1.week.from_now, capacity: 4,
                     price: 120, location_area: "Denver", address: "5 Light St", status: :published)
  end
  let!(:spot) { workshop.spots.create!(photographer: photographer) }

  def finish_workshop
    workshop.update_column(:starts_at, 2.hours.ago)
    sign_in host
    post complete_workshop_path(workshop)
    sign_out host
  end

  def leave_feedback(user, comment)
    sign_in user
    post workshop_spot_workshop_feedbacks_path(spot),
         params: { workshop_feedback: { rating: 5, comment: comment } }
    sign_out user
  end

  it "credits the spot once both sides post" do
    finish_workshop
    leave_feedback(photographer, "Great direction and a safe set.")
    expect(spot.reload).to be_reserved
    leave_feedback(host, "Respectful and well prepared.")
    expect(spot.reload).to be_credited
  end

  it "blocks new bookings until workshop feedback is posted" do
    finish_workshop
    sign_in photographer
    get new_booking_path
    expect(response).to redirect_to(new_workshop_spot_workshop_feedback_path(spot))
  end

  it "clears the debt when the host marks a no-show" do
    finish_workshop
    sign_in host
    post no_show_workshop_path(workshop), params: { spot_id: spot.id }
    expect(spot.reload).to be_no_show
    expect(photographer.has_pending_feedback?).to be false
    expect(host.has_pending_feedback?).to be false
  end

  it "keeps outsiders from posting" do
    finish_workshop
    expect { leave_feedback(outsider, "I wasn't even there.") }.not_to change(WorkshopFeedback, :count)
  end

  it "doesn't count workshop credits toward hosting" do
    finish_workshop
    leave_feedback(photographer, "Great direction and a safe set.")
    leave_feedback(host, "Respectful and well prepared.")
    expect(host.credited_workshop_spots.count).to eq(1)
    expect(host.credited_bookings.count).to eq(0)
  end
end