class SafetyChecksController < ApplicationController
  def show
    @buddy = SafetyBuddy.live_by_token(params[:token])
    return render :expired, status: :not_found unless @buddy

    @booking = @buddy.booking
  end
end