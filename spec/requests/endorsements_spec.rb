require "rails_helper"

RSpec.describe "Endorsements", type: :request do
  let(:photographer) { User.create!(email: "e-p@example.com", password: "password123", approval_status: :approved, role: :photographer) }
  let(:model)        { User.create!(email: "e-m@example.com", password: "password123", approval_status: :approved, role: :model) }
  let(:model2)       { User.create!(email: "e-m2@example.com", password: "password123", approval_status: :approved, role: :model) }

  def finished_session(with_model)
    Booking.create!(model: with_model, photographer: photographer, requester: photographer)
           .tap(&:confirm!).tap(&:complete!)
  end

  def credited_session(with_model, picks)
    booking = finished_session(with_model)
    Feedback.create!(booking: booking, author: photographer, rating: 5, comment: "Lovely to work with.")
    Feedback.create!(booking: booking, author: with_model, rating: 5, comment: "Felt safe the whole time.", endorsements: picks)
    booking
  end

  it "saves the chips from feedback, keeping only ones meant for that person" do
    booking = finished_session(model)
    sign_in model
    post booking_feedbacks_path(booking),
         params: { feedback: { rating: 5, comment: "Great session, very respectful.",
                               endorsements: ["respected_boundaries", "prepared", ""] } }
    expect(Feedback.last.endorsements).to eq(["respected_boundaries"])
  end

  it "only shows a chip once two different people have picked it" do
    credited_session(model, ["respected_boundaries", "direction"])
    expect(Endorsements.tally(photographer)).to be_empty

    credited_session(model2, ["respected_boundaries"])
    expect(Endorsements.tally(photographer)).to eq([["Respected boundaries", 2]])
  end

  it "doesn't count the same person twice" do
    credited_session(model, ["respected_boundaries"])
    credited_session(model, ["respected_boundaries"])
    expect(Endorsements.tally(photographer)).to be_empty
  end
end