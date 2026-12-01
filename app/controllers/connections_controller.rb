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

    if @connection.save
      redirect_to profile_path(other.profile), notice: "Connection request sent to #{other.display_name}."
    else
      redirect_to profile_path(other.profile), alert: @connection.errors.full_messages.to_sentence
    end
  end

  def accept
    authorize @connection
    @connection.accept!
    redirect_back fallback_location: connections_path,
      notice: "You're now connected with #{@connection.requester.display_name}."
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
end