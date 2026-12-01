require "rails_helper"

RSpec.describe "Safety reports", type: :request do
  let(:model)        { User.create!(email: "sr2-m@example.com", password: "password123", approval_status: :approved, role: :model) }
  let(:photographer) { User.create!(email: "sr2-p@example.com", password: "password123", approval_status: :approved, role: :photographer) }
  let(:outsider)     { User.create!(email: "sr2-o@example.com", password: "password123", approval_status: :approved, role: :photographer) }
  let(:admin) do
    User.create!(email: "sr2-a@example.com", password: "password123", approval_status: :approved, role: :photographer)
        .tap { |u| u.update!(role: :admin) }
  end

  let(:booking) do
    Booking.create!(model: model, photographer: photographer, requester: model).tap do |b|
      b.confirm!
      b.complete!
    end
  end

  let(:workshop) do
    Workshop.create!(host: model, title: "Studio light", description: "Small group figure study.",
                     shoot_type: Profile::SHOOT_TYPES.first, starts_at: 1.week.from_now, capacity: 4,
                     price: 100, location_area: "Denver", address: "1 Light St", status: :published)
  end
  let(:spot) { workshop.spots.create!(photographer: photographer) }

  it "lets someone on a booking file a report, which clears their feedback" do
    sign_in model
    post booking_safety_reports_path(booking), params: { safety_report: { body: "Made me uncomfortable during the shoot." } }
    expect(SafetyReport.last.booking).to eq(booking)
    expect(model.has_pending_feedback?).to be false
  end

  it "lets a workshop attendee report instead of leaving feedback" do
    spot
    workshop.update_column(:starts_at, 2.hours.ago)
    workshop.complete!

    sign_in photographer
    post workshop_spot_safety_reports_path(spot), params: { safety_report: { body: "The host ignored the posted boundaries." } }
    expect(photographer.has_pending_feedback?).to be false
  end

  it "keeps the booking gate working after a workshop report" do
    spot
    SafetyReport.create!(workshop_spot: spot, reporter: photographer, body: "An unrelated workshop concern.")
    booking # photographer now owes booking feedback
    expect(photographer.has_pending_feedback?).to be true
  end

  it "won't let an outsider file a report" do
    sign_in outsider
    expect {
      post booking_safety_reports_path(booking), params: { safety_report: { body: "I wasn't even there." } }
    }.not_to change(SafetyReport, :count)
  end

  it "keeps reports away from everyone but admins" do
    report = SafetyReport.create!(booking: booking, reporter: model, body: "Something happened on set.")

    sign_in photographer
    get admin_safety_report_path(report)
    expect(response).to redirect_to(root_path)

    sign_in admin
    post review_admin_safety_report_path(report), params: { admin_note: "Called both members." }
    expect(report.reload).to be_reviewed
  end
end