class Inbox
  def initialize(user)
    @user = user
  end

  def connection_requests
    @user.received_connections.pending.includes(requester: :profile).order(created_at: :desc)
  end

  # Requested bookings where the other person asked, so it's yours to confirm.
  def booking_requests
    Booking.requested
           .where("model_id = :id OR photographer_id = :id", id: @user.id)
           .where.not(requester_id: @user.id)
           .includes(model: :profile, photographer: :profile)
  end

  def chaperones_to_acknowledge
    Booking.where(photographer: @user, chaperone: true, chaperone_acknowledged_at: nil,
                  status: [:requested, :confirmed]).includes(model: :profile)
  end

  # Pending applications on your open calls.
  def applications_to_review
    CallApplication.pending.joins(:casting_call)
                   .where(casting_calls: { user_id: @user.id, status: CastingCall.statuses[:accepting] })
                   .includes(:casting_call, applicant: :profile)
                   .order(:created_at)
  end

  # Photographer: photos due within a few days, or already late.
  def deliveries_due
    Booking.where(photographer: @user, status: Booking::DELIVERY_STATUSES, delivered_at: nil)
           .where("delivery_due_on <= ?", Date.current + Booking::DELIVERY_HEADS_UP)
           .order(:delivery_due_on)
           .includes(model: :profile)
  end

  # Model: photos delivered that she hasn't said were on time or not yet.
  def photos_delivered
    Booking.where(model: @user, model_on_time: nil)
           .where.not(delivered_at: nil)
           .includes(photographer: :profile)
  end

  # New trips to your nearest city since you last looked at Coming to town.
  def trips_to_my_city
    metro = @user.profile&.metro
    return Trip.none if metro.blank?

    Trip.for_viewer(@user).where(metro: metro)
        .where("trips.created_at > ?", @user.trips_seen_at || @user.created_at)
        .order(:starts_on)
        .includes(user: :profile)
  end

  def bookings_owing_feedback
    @user.bookings_awaiting_feedback.includes(model: :profile, photographer: :profile)
  end

  def workshop_spots_owing_feedback
    @user.workshop_spots_awaiting_feedback.includes(photographer: :profile, workshop: { host: :profile })
  end

  def workshops_to_complete
    @user.hosted_workshops.published.where("starts_at <= ?", Time.current)
  end

  def pending_applications
    @user.admin_role? ? User.application_pending : User.none
  end

  def pending_reports
    @user.admin_role? ? SafetyReport.pending_review : SafetyReport.none
  end

  def count
    @count ||= [connection_requests, booking_requests, chaperones_to_acknowledge, applications_to_review,
                deliveries_due, photos_delivered, trips_to_my_city,
                bookings_owing_feedback, workshop_spots_owing_feedback, workshops_to_complete,
                pending_applications, pending_reports].sum(&:count)
  end

  def empty?
    count.zero?
  end
end