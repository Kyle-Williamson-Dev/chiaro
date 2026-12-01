class ExpireStaleBookingRequestsJob < ApplicationJob
  queue_as :default

  def perform
    Booking.requested
           .where("created_at < ?", Booking::REQUEST_EXPIRES_AFTER.ago)
           .find_each(&:expire!)
  end
end