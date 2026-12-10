class CastingCallsController < ApplicationController
  before_action :authenticate_user!
  before_action :approved_only
  before_action :set_call, only: [:show, :close]

  def index
    @metro = params.key?(:metro) ? params[:metro].presence_in(Metros::ALL) : current_user.profile&.metro
    scope = CastingCall.for_viewer(current_user).order(:starts_on).includes(user: :profile)
    @calls = @metro ? scope.where(metro: @metro) : scope.limit(100)
    @my_calls = CastingCall.where(user: current_user).order(created_at: :desc).limit(20)
  end

  def show
    unless @call.visible_to?(current_user)
      return redirect_to casting_calls_path, alert: "That call isn't open to you."
    end

    @mine = @call.user == current_user
    @my_application = @call.application_from(current_user)
    if @mine || current_user.admin_role?
      @applications = @call.applications.includes(applicant: :profile).order(:created_at)
    end
  end

  def new
    return redirect_to(casting_calls_path, alert: "Only models and photographers can post calls.") unless can_post?
    @call = CastingCall.new(starts_on: Date.current + 7, metro: current_user.profile&.metro)
  end

  def create
    return redirect_to(casting_calls_path, alert: "Only models and photographers can post calls.") unless can_post?

    @call = CastingCall.new(call_params)
    @call.user = current_user
    @call.planned = Boundaries.clean(params.dig(:booking, :planned))

    if @call.save
      redirect_to casting_call_path(@call), notice: "Call posted. #{@call.seeking.capitalize.pluralize} can see it now."
    else
      render :new, status: :unprocessable_entity
    end
  end

  def close
    unless @call.user == current_user
      return redirect_to casting_call_path(@call), alert: "Only the person who posted this call can close it."
    end

    @call.update!(status: :closed)
    @call.applications.pending.update_all(status: CallApplication.statuses[:declined], updated_at: Time.current)
    redirect_to casting_call_path(@call), notice: "Call closed."
  end

  private

  def set_call
    @call = CastingCall.find(params[:id])
  end

  def can_post?
    current_user.model_role? || current_user.photographer_role?
  end

  def call_params
    params.require(:casting_call).permit(:title, :description, :metro, :starts_on, :ends_on,
                                         :kind, :spots, :rate, :rate_unit, mood_board: [])
  end

  def approved_only
    return if current_user.application_approved? || current_user.admin_role?
    redirect_to root_path, alert: "Calls open up once your application is approved."
  end
end