require "rails_helper"

RSpec.describe ExpireStaleBookingRequestsJob do
  let(:model)        { User.create!(email: "ex-m@example.com", password: "password123", approval_status: :approved, role: :model) }
  let(:photographer) { User.create!(email: "ex-p@example.com", password: "password123", approval_status: :approved, role: :photographer) }

  def booking(age, confirm: false)
    Booking.create!(model: model, photographer: photographer, requester: photographer).tap do |b|
      b.confirm! if confirm
      b.update_column(:created_at, age.ago)
    end
  end

  it "expires requests nobody answered in time" do
    stale = booking(8.days)
    described_class.perform_now
    expect(stale.reload).to be_expired
  end

  it "leaves recent requests alone" do
    fresh = booking(2.days)
    described_class.perform_now
    expect(fresh.reload).to be_requested
  end

  it "never touches a confirmed booking" do
    confirmed = booking(30.days, confirm: true)
    described_class.perform_now
    expect(confirmed.reload).to be_confirmed
  end
end