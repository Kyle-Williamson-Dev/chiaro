class SendFeedbackRemindersJob < ApplicationJob
  queue_as :default

  REMINDER_DAYS = [3, 7, 14]

  def perform
    dates = REMINDER_DAYS.map { |n| n.days.ago.to_date }
    remind_bookings(dates)
    remind_workshops(dates)
  end

  private

  def remind_bookings(dates)
    Booking.feedback_pending.where("completed_at::date IN (?)", dates).find_each do |booking|
      [booking.model, booking.photographer].each do |user|
        next unless booking.awaiting_feedback_from?(user)

        FeedbackReminderMailer.with(booking: booking, user: user).reminder.deliver_now
      end
    end
  end

  # One email per person per workshop, so a host with many attendees gets one, not ten.
  def remind_workshops(dates)
    owed = Hash.new { |hash, key| hash[key] = [] }

    WorkshopSpot.reserved
                .joins(:workshop)
                .where(workshops: { status: Workshop.statuses[:completed] })
                .where("workshops.completed_at::date IN (?)", dates)
                .includes(:photographer, workshop: :host)
                .find_each do |spot|
      [spot.photographer, spot.workshop.host].each do |user|
        owed[[user, spot.workshop]] << spot if spot.awaiting_feedback_from?(user)
      end
    end

    owed.each do |(user, workshop), spots|
      FeedbackReminderMailer.with(user: user, workshop: workshop, spots: spots).workshop_reminder.deliver_now
    end
  end
end