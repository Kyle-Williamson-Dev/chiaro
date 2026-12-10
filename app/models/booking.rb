class Booking < ApplicationRecord
  include AASM

  REQUEST_EXPIRES_AFTER = 7.days
  DELIVERY_WINDOW       = 3.weeks # default time from the shoot to delivered photos
  DELIVERY_HEADS_UP     = 3.days  # when the photographer's inbox starts reminding him
  DELIVERY_STATUSES     = %w[confirmed feedback_pending credited disputed].freeze

  belongs_to :model, class_name: "User"
  belongs_to :photographer, class_name: "User"
  belongs_to :requester, class_name: "User", optional: true
  belongs_to :cancelled_by, class_name: "User", optional: true
  belongs_to :casting_call, optional: true
  validates :requester, presence: true, on: :create
  validate :parties_have_correct_roles
  # Required when someone requests a session, not on older records.
  validates :starts_at, :ends_at, :location, presence: true, on: :request
  validate :ends_after_it_starts, on: :request
  validate :starts_in_the_future, on: :request
  validate :time_zone_is_real, on: :request
  has_many :feedbacks, dependent: :destroy
  has_many :safety_reports, dependent: :destroy
  has_many :safety_buddies, dependent: :destroy
  before_save :lock_boundaries, if: -> { will_save_change_to_status?(to: "confirmed") }
  before_save :set_delivery_due_on, if: -> { will_save_change_to_status?(to: "confirmed") }

  enum :status, {
    requested: 0,
    confirmed: 1,
    completed: 2,
    feedback_pending: 3,
    credited: 4,
    disputed: 5,
    cancelled: 6
  }

  enum :cancel_reason, { changed_plans: 0, no_response: 1, no_show: 2, other: 3 }, prefix: :cancelled_for

  aasm column: :status, enum: true do
    state :requested, initial: true
    state :confirmed
    state :completed
    state :feedback_pending
    state :credited
    state :disputed
    state :cancelled

    event :confirm do
      transitions from: :requested, to: :confirmed
    end

    event :complete do
      transitions from: :confirmed, to: :feedback_pending
      after do
        update(completed_at: Time.current)
      end
    end

    event :credit do
      transitions from: :feedback_pending, to: :credited,
        guard: :both_sides_gave_feedback?
    end

    event :dispute do
      transitions from: [:confirmed, :feedback_pending], to: :disputed
    end

    event :resolve_dispute do
      transitions from: :disputed, to: :feedback_pending
    end

    event :cancel do
      transitions from: [:requested, :confirmed], to: :cancelled
    end
  end

  def both_sides_gave_feedback?
    feedbacks.where(author_id: model_id).exists? &&
      feedbacks.where(author_id: photographer_id).exists?
  end

  def awaiting_feedback_from?(user)
    !feedbacks.exists?(author_id: user.id) &&
      !safety_reports.exists?(reporter_id: user.id)
  end

  def feedback_revealed?
    feedbacks.distinct.count(:author_id) >= 2
  end

  def visible_feedbacks_for(user)
    return feedbacks if feedback_revealed? || user.admin_role?
    feedbacks.where(author: user)
  end

  def cancel_by!(user, reason:)
    assign_attributes(cancelled_by: user, cancel_reason: reason, cancelled_at: Time.current)
    cancel!
  end

  # Cancelled by the system after nobody answered the request.
  def expire!
    assign_attributes(cancelled_by: nil, cancel_reason: :no_response, cancelled_at: Time.current)
    cancel!
  end

  def expired?
    cancelled? && cancelled_by_id.nil? && cancelled_for_no_response?
  end

  def expires_at
    created_at + REQUEST_EXPIRES_AFTER
  end

  def local_starts_at
    starts_at&.in_time_zone(time_zone)
  end

  def local_ends_at
    ends_at&.in_time_zone(time_zone)
  end

  def when_label
    return unless starts_at && ends_at
    "#{local_starts_at.strftime('%A, %B %-d · %-l:%M %p')} – #{local_ends_at.strftime('%-l:%M %p %Z')}"
  end

  # Set when the booking came from a casting call. Stored as cents; unit 1 means flat fee.
  def rate_label
    Rates.label(rate_cents, rate_unit == 1 ? "flat" : "hourly")
  end

  # Each planned item paired with the model's answer. Once confirmed, this uses the locked copy.
  def boundary_check
    answers = agreed_boundaries || planned.index_with { |key| model.boundary_for(key) }
    planned.map { |key| [key, answers[key] || "no"] }
  end

  def outside_boundaries
    boundary_check.select { |_, level| level == "no" }.map(&:first)
  end

  def talk_first
    boundary_check.select { |_, level| level == "ask" }.map(&:first)
  end

  # Buddies can be added from the time a booking has a date until a day after it ends.
  def safety_buddy_window_open?
    starts_at.present? && !cancelled? && ends_at > SafetyBuddy::LINK_LASTS.ago
  end

  # Photo delivery

  def delivery_open?
    DELIVERY_STATUSES.include?(status)
  end

  def session_started?
    starts_at.nil? || starts_at <= Time.current
  end

  def delivered?
    delivered_at.present?
  end

  def local_delivered_on
    delivered_at&.in_time_zone(time_zone)&.to_date
  end

  def delivered_on_time?
    delivered? && delivery_due_on.present? && local_delivered_on <= delivery_due_on
  end

  def days_late
    return 0 unless delivered? && delivery_due_on
    [(local_delivered_on - delivery_due_on).to_i, 0].max
  end

  def delivery_overdue?
    !delivered? && delivery_due_on.present? && Time.current.in_time_zone(time_zone).to_date > delivery_due_on
  end

  private

  def ends_after_it_starts
    if starts_at && ends_at && ends_at <= starts_at
      errors.add(:ends_at, "must be after the start time")
    end
  end

  def starts_in_the_future
    errors.add(:starts_at, "must be in the future") if starts_at && starts_at <= Time.current
  end

  def time_zone_is_real
    errors.add(:time_zone, "isn't a recognized time zone") unless ActiveSupport::TimeZone[time_zone.to_s]
  end

  def parties_have_correct_roles
    if model && !model.model_role?
      errors.add(:model, "must be a model")
    end
    if photographer && !photographer.photographer_role?
      errors.add(:photographer, "must be a photographer")
    end
  end

  def lock_boundaries
    self.planned = Boundaries.clean(planned)
    self.agreed_boundaries = planned.index_with { |key| model.boundary_for(key) }
  end

  def set_delivery_due_on
    shoot_day = (ends_at || Time.current).in_time_zone(time_zone).to_date
    self.delivery_due_on ||= shoot_day + DELIVERY_WINDOW
  end
end