class BookingsController < ApplicationController
  before_action :authenticate_user!
  before_action :require_feedback_first, only: [:new, :create]

  rescue_from AASM::InvalidTransition do
    redirect_to @booking, alert: "That action isn't available for this booking right now."
  end

  def index
    @bookings = policy_scope(Booking).includes(model: :profile, photographer: :profile)
  end

  def show
    @booking = Booking.find(params[:id])
    authorize @booking
  end

  def new
    @booking = Booking.new
    authorize @booking
    load_counterparts
  end

  def create
    authorize Booking

    @booking = Booking.new(requester: current_user)
    other = counterparts.find_by(id: params.dig(:booking, counterpart_key))

    if current_user.photographer_role?
      @booking.photographer = current_user
      @booking.model = other
    else
      @booking.model = current_user
      @booking.photographer = other
    end

    if @booking.save
      redirect_to @booking, notice: "Booking requested."
    else
      load_counterparts
      render :new, status: :unprocessable_entity
    end
  end

  def confirm
    @booking = Booking.find(params[:id])
    authorize @booking
    @booking.confirm!
    redirect_to @booking, notice: "Booking confirmed."
  end

  def complete
    @booking = Booking.find(params[:id])
    authorize @booking
    @booking.complete!
    redirect_to @booking, notice: "Booking marked complete. Feedback is now required from both sides."
  end

  def cancel
    @booking = Booking.find(params[:id])
    authorize @booking
    reason = Booking.cancel_reasons.key?(params[:cancel_reason]) ? params[:cancel_reason] : "other"
    @booking.cancel_by!(current_user, reason: reason)
    redirect_to @booking, notice: "Booking cancelled."
  end

  private

  def require_feedback_first
    if (pending = current_user.bookings_awaiting_feedback.first)
      other = pending.model == current_user ? pending.photographer : pending.model
      redirect_to new_booking_feedback_path(pending),
        alert: "Leave feedback for your session with #{other.display_name} to book again."
    elsif (spot = current_user.workshop_spots_awaiting_feedback.first)
      redirect_to new_workshop_spot_workshop_feedback_path(spot),
        alert: "Leave feedback for your workshop with #{spot.other_party_for(current_user).display_name} to book again."
    end
  end

  # The form field for the other person: models pick a photographer, photographers pick a model.
  def counterpart_key
    current_user.photographer_role? ? :photographer_id == :x ? nil : :model_id : :photographer_id
  end
  helper_method :counterpart_key

  # Only approved members of the opposite role can be booked.
  def counterparts
    role = current_user.photographer_role? ? :model : :photographer
    User.where(role: role).application_approved.where.not(id: current_user.id)
  end

  def load_counterparts
    @counterparts = counterparts.includes(:profile).sort_by(&:display_name)
  end
end