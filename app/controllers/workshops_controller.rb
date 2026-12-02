class WorkshopsController < ApplicationController
  before_action :authenticate_user!
  before_action :set_workshop, except: [:index, :new, :create]

  def index
    @workshops = policy_scope(Workshop).upcoming.includes(host: :profile)
  end

  def show
    authorize @workshop
    @spots = @workshop.spots.where.not(status: :cancelled)
                      .includes(feedbacks: :author, photographer: :profile)
    unless @workshop.host == current_user || current_user.admin_role?
      @spots = @spots.where(photographer: current_user)
    end
  end

  def new
    @workshop = Workshop.new
    authorize @workshop
  end

  def create
    @workshop = current_user.hosted_workshops.new
    assign_in_workshop_zone(@workshop)
    authorize @workshop
    if @workshop.save
      redirect_to @workshop, notice: "Draft saved. Publish it when you're ready."
    else
      render :new, status: :unprocessable_entity
    end
  end

  def edit
    authorize @workshop
  end

  def update
    authorize @workshop
    assign_in_workshop_zone(@workshop)
    if @workshop.save
      redirect_to @workshop, notice: "Workshop updated."
    else
      render :edit, status: :unprocessable_entity
    end
  end

  def publish
    authorize @workshop
    @workshop.published!
    redirect_to @workshop, notice: "Workshop published. Photographers can reserve spots now."
  end

  def cancel
    authorize @workshop
    Workshop.transaction do
      @workshop.cancelled!
      @workshop.reserved_spots.each(&:cancel!)
    end
    redirect_to @workshop, notice: "Workshop cancelled."
  end

  def reserve
    authorize @workshop

    # Lock the workshop so two photographers can't both take the last spot.
    reserved = @workshop.with_lock do
      next false if @workshop.full?

      spot = @workshop.spots.find_or_initialize_by(photographer: current_user)
      spot.status = :reserved
      spot.cancelled_at = nil
      spot.save
    end

    if reserved
      redirect_to @workshop, notice: "Spot reserved. The address is below."
    else
      redirect_to @workshop, alert: "Sorry, that workshop just filled up."
    end
  end

  def leave
    authorize @workshop
    @workshop.reserved_spots.find_by!(photographer: current_user).cancel!
    redirect_to @workshop, notice: "You've given up your spot."
  end

  def complete
    authorize @workshop
    @workshop.complete!
    redirect_to @workshop, notice: "Workshop complete. Feedback is now open for everyone who attended."
  end

  def no_show
    authorize @workshop, :mark_no_show?
    spot = @workshop.reserved_spots.find(params[:spot_id])

    if spot.feedbacks.exists?
      redirect_to @workshop, alert: "Feedback has already been posted for this spot."
    else
      spot.mark_no_show!
      redirect_to @workshop, notice: "#{spot.photographer.display_name} marked as a no-show."
    end
  end

  private

  def set_workshop
    @workshop = Workshop.find(params[:id])
  end

  def workshop_params
    params.require(:workshop).permit(:title, :description, :shoot_type, :starts_at, :time_zone,
                                     :capacity, :price, :location_area, :address, :boundaries)
  end

    # Read "6:00 PM" in the workshop's own time zone, not the server's.
  def assign_in_workshop_zone(workshop)
    attrs = workshop_params
    workshop.assign_attributes(attrs.except(:starts_at))

    zone = ActiveSupport::TimeZone[workshop.time_zone.to_s] || Time.zone
    if attrs.key?(:starts_at)
      workshop.starts_at = attrs[:starts_at].present? ? zone.parse(attrs[:starts_at]) : nil
    end
  end
end