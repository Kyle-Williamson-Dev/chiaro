class PurgeSafetyBuddiesJob < ApplicationJob
  queue_as :default

  # Deletes buddy contact info a day after the shoot, or as soon as the booking is cancelled.
  def perform
    SafetyBuddy.joins(:booking)
               .where("bookings.ends_at < :cutoff OR bookings.status = :cancelled",
                      cutoff: SafetyBuddy::LINK_LASTS.ago, cancelled: Booking.statuses[:cancelled])
               .delete_all
  end
end