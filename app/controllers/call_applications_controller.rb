class CallApplicationsController < ApplicationController
  before_action :authenticate_user!
  before_action :set_application, only: [:accept, :decline, :withdraw]

  def create
    call = CastingCall.find(params[:casting_call_id])
    application = call.applications.new(
      applicant: current_user,
      note: params.dig(:call_application, :note),
      boundaries_pledged_at: (Time.current if params[:pledge] == "1")
    )

    if application.save
      redirect_to casting_call_path(call), notice: "Applied. #{call.user.display_name} will see it in their inbox."
    else
      redirect_to casting_call_path(call), alert: application.errors.full_messages.to_sentence
    end
  end

  # The poster picks this applicant and proposes a date, time and place.
  def accept
    return unless poster_only

    problem =
      if !@application.pending?
        "That application isn't pending."
      elsif !@call.spots_left.positive?
        "This call is already full."
      elsif @application.blocked?
        "You can't book this member."
      elsif current_user.has_pending_feedback?
        "Leave your outstanding feedback before booking again."
      elsif current_user.photographer_role? && params[:pledge] != "1"
        "Read #{@application.applicant.display_name}'s boundaries and tick the pledge to accept."
      end
    return redirect_to(casting_call_path(@call), alert: problem) if problem

    pledged_at = current_user.photographer_role? ? Time.current : @application.boundaries_pledged_at
    booking = Booking.new(model: @application.model_user, photographer: @application.photographer_user,
                          requester: current_user, planned: @call.planned, casting_call: @call,
                          rate_cents: @call.rate_cents, rate_unit: CastingCall.rate_units[@call.rate_unit])
    assign_schedule(booking)

    unless booking.valid?([:create, :request])
      return redirect_to casting_call_path(@call), alert: booking.errors.full_messages.to_sentence
    end

    @application.accept_with!(booking, pledged_at: pledged_at)
    redirect_to booking_path(booking),
      notice: "Booking request sent to #{@application.applicant.display_name}. They'll confirm it."
  end

  def decline
    return unless poster_only
    @application.update!(status: :declined) if @application.pending?
    redirect_to casting_call_path(@call), notice: "Application declined."
  end

  def withdraw
    unless @application.applicant == current_user
      return redirect_to casting_call_path(@call), alert: "That isn't your application."
    end
    @application.update!(status: :withdrawn) if @application.pending?
    redirect_to casting_call_path(@call), notice: "Application withdrawn."
  end

  private

  def set_application
    @application = CallApplication.find(params[:id])
    @call = @application.casting_call
  end

  def poster_only
    return true if @call.user == current_user
    redirect_to casting_call_path(@call), alert: "Only the person who posted this call can do that."
    false
  end

  # Same approach as bookings: read the times in the booking's own time zone.
  def assign_schedule(booking)
    attrs = params.fetch(:booking, {}).permit(:starts_at, :ends_at, :time_zone, :location)
    booking.time_zone = attrs[:time_zone] if attrs[:time_zone].present?
    booking.location = attrs[:location]

    zone = ActiveSupport::TimeZone[booking.time_zone.to_s] || Time.zone
    booking.starts_at = attrs[:starts_at].present? ? zone.parse(attrs[:starts_at]) : nil
    booking.ends_at   = attrs[:ends_at].present?   ? zone.parse(attrs[:ends_at])   : nil
  end
end