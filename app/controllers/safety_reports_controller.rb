class SafetyReportsController < ApplicationController
  before_action :authenticate_user!
  before_action :set_subject

  def new
    @report = build_report
    authorize @report
  end

  def create
    @report = build_report
    @report.body = params.require(:safety_report)[:body]
    authorize @report

    if @report.save
      redirect_to return_path,
        notice: "Report received. Only Chiaro admins can read it, and you no longer owe feedback for this session."
    else
      render :new, status: :unprocessable_entity
    end
  end

  private

  def set_subject
    if params[:booking_id]
      @booking = Booking.find(params[:booking_id])
    else
      @spot = WorkshopSpot.find(params[:workshop_spot_id])
    end
  end

  def build_report
    SafetyReport.new(reporter: current_user, booking: @booking, workshop_spot: @spot)
  end

  def return_path
    @booking ? booking_path(@booking) : workshop_path(@spot.workshop)
  end
end