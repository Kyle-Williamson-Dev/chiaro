require "rails_helper"

RSpec.describe "Casting calls", type: :request do
  let(:model)         { User.create!(email: "cc-m@example.com", password: "password123", approval_status: :approved, role: :model) }
  let(:model2)        { User.create!(email: "cc-m2@example.com", password: "password123", approval_status: :approved, role: :model) }
  let(:photographer)  { User.create!(email: "cc-p@example.com", password: "password123", approval_status: :approved, role: :photographer) }
  let(:photographer2) { User.create!(email: "cc-p2@example.com", password: "password123", approval_status: :approved, role: :photographer) }

  def call_by(user, **attrs)
    CastingCall.create!({ user: user, title: "Window light figure studies",
                          description: "Soft window light, fine art nudes.", metro: "Denver, CO",
                          starts_on: Date.current + 7, rate: "150", rate_unit: "hourly",
                          planned: ["nude"] }.merge(attrs))
  end

  def schedule
    day = (Date.current + 7).iso8601
    { booking: { starts_at: "#{day}T10:00", ends_at: "#{day}T13:00",
                 time_zone: "Mountain Time (US & Canada)", location: "Studio 9" } }
  end

  def apply(call, as:, pledge: nil)
    sign_in as
    post casting_call_call_applications_path(call),
         params: { call_application: { note: "Love this concept." }, pledge: pledge }.compact
  end

  it "posts a paid call and refuses one without a rate" do
    sign_in photographer
    base = { title: "Shadows", description: "Hard light and shadow play.", metro: "Denver, CO",
             starts_on: (Date.current + 7).iso8601, kind: "one_on_one", rate_unit: "flat" }
    post casting_calls_path, params: { casting_call: base.merge(rate: "200") }
    expect(CastingCall.last.rate_cents).to eq(20000)

    post casting_calls_path, params: { casting_call: base.merge(rate: "0") }
    expect(CastingCall.count).to eq(1)
  end

  it "only lets the other role apply" do
    call = call_by(photographer)
    apply(call, as: photographer2)
    expect(call.applications.count).to eq(0)

    apply(call, as: model)
    expect(call.applications.count).to eq(1)
  end

  it "makes a photographer pledge when applying to a model's call" do
    call = call_by(model)
    apply(call, as: photographer)
    expect(call.applications.count).to eq(0)

    apply(call, as: photographer, pledge: "1")
    expect(call.applications.last.boundaries_pledged_at).to be_present
  end

  it "accepting connects them and sends the applicant a booking request with the plan and rate" do
    call = call_by(photographer)
    apply(call, as: model)
    application = CallApplication.last

    sign_in photographer
    post accept_call_application_path(application), params: schedule.merge(pledge: "1")

    booking = application.reload.booking
    expect(booking).to be_requested
    expect(booking.requester).to eq(photographer)
    expect(booking.planned).to eq(["nude"])
    expect(booking.rate_cents).to eq(15000)
    expect(model.connected_with?(photographer)).to be true
    expect(call.reload).to be_filled
  end

  it "fills a group call only when every spot is taken" do
    call = call_by(photographer, kind: "small_group", spots: 2)
    apply(call, as: model)
    apply(call, as: model2)
    first, second = call.applications.order(:id).to_a

    sign_in photographer
    post accept_call_application_path(first), params: schedule.merge(pledge: "1")
    expect(call.reload).to be_accepting

    post accept_call_application_path(second), params: schedule.merge(pledge: "1")
    expect(call.reload).to be_filled
  end

  it "won't let someone a model declined apply to her call" do
    Connection.create!(requester: photographer, recipient: model, status: :declined)
    call = call_by(model)
    apply(call, as: photographer, pledge: "1")
    expect(call.applications.count).to eq(0)
  end

  it "tells the poster about new applications in their inbox" do
    call = call_by(photographer)
    apply(call, as: model)
    expect(Inbox.new(photographer).applications_to_review.count).to eq(1)
  end

  it "lists only live calls from the other role" do
    past = call_by(photographer)
    past.update_columns(starts_on: Date.current - 5, ends_on: Date.current - 3)
    live = call_by(photographer2)
    same_role = call_by(model2)

    visible = CastingCall.for_viewer(model)
    expect(visible).to include(live)
    expect(visible).not_to include(past)
    expect(visible).not_to include(same_role)
  end
end