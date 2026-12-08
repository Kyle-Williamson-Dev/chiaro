class TripsController < ApplicationController
  before_action :authenticate_user!
  before_action :approved_only

  # "Coming to town": defaults to your nearest city; "All cities" shows everything upcoming.
  def index
    @metro = params.key?(:metro) ? params[:metro].presence_in(Metros::ALL) : current_user.profile&.metro
    scope = Trip.for_viewer(current_user).order(:starts_on).includes(user: :profile)
    @trips = @metro ? scope.where(metro: @metro) : scope.limit(100)
    @my_trips = Trip.upcoming.where(user: current_user).order(:starts_on)
    current_user.update_column(:trips_seen_at, Time.current)
  end

  def new
    @trip = Trip.new
  end

  def create
    @trip = Trip.new(params.require(:trip).permit(:metro, :starts_on, :ends_on, :note))
    @trip.user = current_user
    if @trip.save
      redirect_to trips_path, notice: "Trip to #{@trip.metro} added. It shows on your profile and to members there."
    else
      render :new, status: :unprocessable_entity
    end
  end

  def destroy
    Trip.where(user: current_user).find(params[:id]).destroy
    redirect_to trips_path, notice: "Trip removed."
  end

  private

  def approved_only
    return if current_user.application_approved? || current_user.admin_role?
    redirect_to root_path, alert: "Travel dates open up once your application is approved."
  end
end