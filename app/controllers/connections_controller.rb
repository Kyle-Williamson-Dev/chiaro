class ConnectionsController < ApplicationController
  before_action :authenticate_user!
  before_action :set_connection, only: [:accept, :decline, :destroy]

  def index
    authorize Connection
    @incoming = current_user.received_connections.pending.includes(requester: :profile).order(created_at: :desc)
    @outgoing = current_user.sent_connections.pending.includes(recipient: :profile).order(created_at: :desc)
    @connected = current_user.connected_users.includes(:profile).sort_by(&:display_name)
  end

  def create
    other = User.find(params[:user_id])
    @connection = current_user.sent_connections.new(recipient: other)
    authorize @connection

    if pledge_required?(other)
      return send_to_pledge(other) unless pledged?
      @connection.boundaries_pledged_at = Time.current
    end

    if @connection.save
      redirect_to profile_path(other.profile), notice: "Connection request sent to #{other.display_name}."
    else
      redirect_to profile_path(other.profile), alert: @connection.errors.full_messages.to_sentence
    end
  end

  def accept
    authorize @connection
    other = @connection.requester

    if pledge_required?(other)
      return send_to_pledge(other) unless pledged?
      @connection.update!(boundaries_pledged_at: Time.current)
    end

    @connection.accept!
    redirect_back fallback_location: connections_path,
      notice: "You're now connected with #{other.display_name}."
  end

  def decline
    authorize @connection
    @connection.decline!
    redirect_back fallback_location: connections_path, notice: "Request declined."
  end

  def destroy
    authorize @connection
    other = @connection.other_party_for(current_user)
    @connection.destroy!
    redirect_back fallback_location: connections_path,
      notice: (@connection.accepted? ? "Connection with #{other.display_name} removed." : "Request withdrawn.")
  end

  private

  def set_connection
    @connection = Connection.find(params[:id])
  end

  # A photographer pledges to respect a model's boundaries before connecting, whoever asked first.
  def pledge_required?(other)
    current_user.photographer_role? && other.model_role?
  end

  def pledged?
    params[:pledge] == "1"
  end

  def send_to_pledge(model)
    redirect_to profile_path(model.profile, anchor: "boundaries"),
      alert: "Read #{model.display_name}'s boundaries and tick the pledge to connect."
  end
end