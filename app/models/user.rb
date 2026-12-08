class User < ApplicationRecord
  # Include default devise modules. Others available are:
  # :confirmable, :lockable, :timeoutable, :trackable and :omniauthable
  devise :database_authenticatable, :registerable,
         :recoverable, :rememberable, :validatable

  enum :role, { model: 0, photographer: 1, admin: 2 }, suffix: true
  enum :approval_status, { pending: 0, approved: 1, declined: 2 }, prefix: :application

  # The two sign-up checkboxes. Saved as timestamps when the account is created.
  attr_accessor :age_confirmation, :feedback_commitment

  before_validation :prevent_self_signup_as_admin, on: :create
  before_create :stamp_confirmations

  validates :portfolio_url, format: { with: %r{\Ahttps?://\S+\z}, message: "must start with http:// or https://" }, allow_blank: true
  validates :portfolio_url, :application_note, presence: true, on: :create, if: :application_pending?
  validates :application_note, length: { minimum: 30 }, on: :create, if: :application_pending?
  validate :confirmations_checked, on: :create

  has_many :bookings_as_model, class_name: "Booking", foreign_key: :model_id
  has_many :bookings_as_photographer, class_name: "Booking", foreign_key: :photographer_id
  has_many :hosted_workshops, class_name: "Workshop", foreign_key: :host_id, dependent: :destroy
  has_many :workshop_spots, foreign_key: :photographer_id, dependent: :destroy
  has_many :sent_connections, class_name: "Connection", foreign_key: :requester_id, dependent: :destroy
  has_many :received_connections, class_name: "Connection", foreign_key: :recipient_id, dependent: :destroy
  has_many :trips, dependent: :destroy

  def active_for_authentication?
    super && (application_approved? || admin_role?)
  end

  def inactive_message
    application_approved? ? super : :not_approved
  end

  def age_confirmed?
    age_confirmed_at.present?
  end

  def bookings_awaiting_feedback
    Booking.feedback_pending
           .where("model_id = :id OR photographer_id = :id", id: id)
           .where.not(id: Feedback.where(author_id: id).select(:booking_id))
           .where.not(id: SafetyReport.where(reporter_id: id).where.not(booking_id: nil).select(:booking_id))
  end

  # Spots from completed workshops where this user (host or photographer) hasn't posted or reported yet.
  def workshop_spots_awaiting_feedback
    WorkshopSpot.joins(:workshop)
                .where(status: :reserved, workshops: { status: Workshop.statuses[:completed] })
                .where("workshop_spots.photographer_id = :id OR workshops.host_id = :id", id: id)
                .where.not(id: WorkshopFeedback.where(author_id: id).select(:workshop_spot_id))
                .where.not(id: SafetyReport.where(reporter_id: id).where.not(workshop_spot_id: nil).select(:workshop_spot_id))
  end

  def has_pending_feedback?
    bookings_awaiting_feedback.exists? || workshop_spots_awaiting_feedback.exists?
  end

  has_one :profile, dependent: :destroy
  after_create :create_default_profile

  # Counts toward hosting eligibility, so it stays one-on-one bookings only.
  def credited_bookings
    Booking.where(status: :credited)
         .where("model_id = :id OR photographer_id = :id", id: id)
  end

  # Workshop credits show on profiles but don't count toward hosting.
  def credited_workshop_spots
    WorkshopSpot.credited.joins(:workshop)
                .where("workshop_spots.photographer_id = :id OR workshops.host_id = :id", id: id)
  end

  def display_name
    profile&.display_name || email.split("@").first
  end

  def connection_with(other)
    Connection.between(self, other).first
  end

  def connected_with?(other)
    Connection.accepted.between(self, other).exists?
  end

  def connected_users
    ids = Connection.accepted.involving(self).pluck(:requester_id, :recipient_id).flatten.uniq - [id]
    User.where(id: ids)
  end

    # Anything a model hasn't answered counts as a no.
  def boundary_for(key)
    boundaries[key.to_s] || "no"
  end

  def boundaries_set?
    boundaries_updated_at.present?
  end

  private

  def prevent_self_signup_as_admin
    self.role = "model" if role == "admin"
  end

  def create_default_profile
    create_profile!(display_name: email.split("@").first)
  end

  # Only blocks an explicit "unchecked" from the sign-up form.
  # Admin approval is the backstop for anything that skips the form.
  def confirmations_checked
    errors.add(:base, "Please confirm you're 18 or older") if age_confirmation.to_s == "0"
    errors.add(:base, "Please agree to leave feedback after every booking") if feedback_commitment.to_s == "0"
  end

  def stamp_confirmations
    now = Time.current
    self.age_confirmed_at = now if age_confirmation.to_s == "1"
    self.feedback_commitment_at = now if feedback_commitment.to_s == "1"
  end
end