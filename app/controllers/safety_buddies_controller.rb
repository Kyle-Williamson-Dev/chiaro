class SafetyBuddiesController < ApplicationController
  before_action :authenticate_user!
  before_action :set_booking

  def new
    @buddy = @booking.safety_buddies.new
  end

  def create
    @buddy = @booking.safety_buddies.new(params.require(:safety_buddy).permit(:name, :contact, :consent))
    @buddy.user = current_user
    if @buddy.save
      redirect_to booking_path(@booking), notice: "Safety buddy added. Send them the private link below."
    else
      render :new, status: :unprocessable_entity
    end
  end

  def destroy
    @booking.safety_buddies.where(user: current_user).destroy_all
    redirect_to booking_path(@booking), notice: "Safety buddy removed. Their link no longer works."
  end

  def check_in
    @booking.safety_buddies.find_by!(user: current_user).update!(checked_in_at: Time.current)
    redirect_to booking_path(@booking), notice: "Checked in. Your buddy can see you're safe."
  end

  private

  # Only the two people on the booking, and only while the booking has a date and isn't over.
  def set_booking
    @booking = Booking.find(params[:booking_id])
    authorize @booking, :show?
    unless @booking.safety_buddy_window_open?
      redirect_to booking_path(@booking), alert: "Safety buddies are available for upcoming sessions with a date and place."
    end
  end
end