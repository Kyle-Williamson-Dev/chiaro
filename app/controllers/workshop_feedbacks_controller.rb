class WorkshopFeedbacksController < ApplicationController
	before_action :authenticate_user!
	before_action :set_spot

	def new
		@feedback = @spot.feedbacks.new
		authorize @feedback
	end

	def create
		@feedback = @spot.feedbacks.new(feedback_params)
		@feedback.author = current_user
		authorize @feedback

		if @feedback.save
			redirect_to @spot.workshop, notice: "Feedback submitted."
		else
			render :new, status: :unprocessable_entity
		end
	end

	private

	def set_spot
		@spot = WorkshopSpot.find(params[:workshop_spot_id])
	end

	def feedback_params
		params.require(:workshop_feedback).permit(:rating, :comment, :credited_name)
	end
end	