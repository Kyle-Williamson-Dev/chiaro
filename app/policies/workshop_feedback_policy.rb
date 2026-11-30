class WorkshopFeedbackPolicy < ApplicationPolicy
  def new?
		create?
	end

	# Party to the spot, workshop completed, spot still open, hasn't posted yet.
	def create?
		spot = record.workshop_spot
		spot.party?(user) &&
			spot.workshop.completed? &&
			spot.reserved? &&
			!spot.feedbacks.exists?(author: user)
	end
end