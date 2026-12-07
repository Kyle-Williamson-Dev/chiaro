require "rails_helper"

RSpec.describe "Bookings", type: :request do
  let(:model) { User.create!(email: "reqmodel@example.com", password: "password123", approval_status: :approved, role: "model") }
  let(:photographer) { User.create!(email: "reqphoto@example.com", password: "password123", approval_status: :approved, role: "photographer") }
  let(:stranger) { User.create!(email: "reqstranger@example.com", password: "password123", approval_status: :approved, role: "model") }

  def schedule
    day = 1.week.from_now.to_date
    { starts_at: "#{day}T10:00", ends_at: "#{day}T13:00", location: "Studio 5, Denver" }
  end

  describe "GET /bookings/:id" do
    it "allows a party to the booking to view it" do
      booking = Booking.create!(model: model, photographer: photographer, requester: model)
      sign_in model

      get booking_path(booking)

      expect(response).to have_http_status(:ok)
    end

    it "blocks someone not on the booking" do
      booking = Booking.create!(model: model, photographer: photographer, requester: model)
      sign_in stranger

      get booking_path(booking)

      expect(response).to redirect_to(root_path)
      expect(flash[:alert]).to eq("You're not authorized to do that.")
    end

    it "redirects to sign in if nobody is logged in" do
      booking = Booking.create!(model: model, photographer: photographer, requester: model)

      get booking_path(booking)

      expect(response).to redirect_to(new_user_session_path)
    end
  end

  describe "POST /bookings" do
    it "allows a booking request when there's no pending feedback" do
      Connection.create!(requester: photographer, recipient: model, status: :accepted)
      sign_in model

      post bookings_path, params: { booking: { photographer_id: photographer.id, **schedule } }

      expect(response).to redirect_to(Booking.last)
      expect(Booking.last.location).to eq("Studio 5, Denver")
    end

    it "requires a date, times and a location" do
      Connection.create!(requester: photographer, recipient: model, status: :accepted)
      sign_in model

      expect {
        post bookings_path, params: { booking: { photographer_id: photographer.id } }
      }.not_to change(Booking, :count)
    end

    it "blocks a new booking if the user has pending feedback" do
      old_booking = Booking.create!(model: model, photographer: photographer, requester: model)
      old_booking.confirm!
      old_booking.complete!
      # model has NOT posted feedback yet, so has_pending_feedback? is true

      sign_in model

      post bookings_path, params: { booking: { photographer_id: photographer.id, **schedule } }

      expect(response).to redirect_to(new_booking_feedback_path(old_booking))
      expect(flash[:alert]).to include("Leave feedback")
    end

    it "lets a photographer request a model" do
      Connection.create!(requester: photographer, recipient: model, status: :accepted)
      sign_in photographer

      post bookings_path, params: { booking: { model_id: model.id, **schedule } }

      booking = Booking.last
      expect(response).to redirect_to(booking)
      expect(booking.model).to eq(model)
      expect(booking.photographer).to eq(photographer)
      expect(booking.requester).to eq(photographer)
    end

    it "won't book a member who hasn't been approved" do
      pending_model = User.create!(email: "pending-m@example.com", password: "password123", role: :model,
                                   portfolio_url: "https://instagram.com/pendingmodel",
                                   application_note: "Still waiting on approval, but eager to start shooting.")
      sign_in photographer
      expect {
        post bookings_path, params: { booking: { model_id: pending_model.id, **schedule } }
      }.not_to change(Booking, :count)
    end

    it "won't book someone you aren't connected with" do
      sign_in photographer
      expect {
        post bookings_path, params: { booking: { model_id: model.id, **schedule } }
      }.not_to change(Booking, :count)
    end
  end

  describe "pending feedback gate" do
    it "sends the user to the feedback form for the booking they owe" do
      model = User.create!(email: "gate-m@example.com", password: "password123", approval_status: :approved, role: :model)
      photographer = User.create!(email: "gate-p@example.com", password: "password123", approval_status: :approved, role: :photographer)
      booking = Booking.create!(model: model, photographer: photographer, requester: model)
      booking.confirm!
      booking.complete!

      sign_in model
      get new_booking_path

      expect(response).to redirect_to(new_booking_feedback_path(booking))
      expect(flash[:alert]).to include(photographer.display_name)
    end
  end
end