class SafetyBuddy < ApplicationRecord
  OVERDUE_AFTER = 30.minutes # how long after the end time before the buddy page warns
  LINK_LASTS    = 24.hours   # how long after the end time the link keeps working

  belongs_to :booking
  belongs_to :user
  has_secure_token :token, length: 32

  attr_accessor :consent

  before_validation :stamp_consent, on: :create

  validates :name, presence: true, length: { maximum: 80 }
  validates :contact, presence: true, length: { maximum: 120 }
  validates :user_id, uniqueness: { scope: :booking_id }
  validate :consent_given, on: :create

  def self.live_by_token(token)
    buddy = find_by(token: token.to_s)
    buddy if buddy && !buddy.expired?
  end

  def expired?
    booking.cancelled? || booking.ends_at.nil? || booking.ends_at < LINK_LASTS.ago
  end

  def checked_in?
    checked_in_at.present?
  end

  def overdue?
    !checked_in? && Time.current > booking.ends_at + OVERDUE_AFTER
  end

  def other_party
    user == booking.model ? booking.photographer : booking.model
  end

  private

  def stamp_consent
    self.consent_confirmed_at = Time.current if consent.to_s == "1"
  end

  def consent_given
    errors.add(:base, "Please confirm your buddy agreed to have their info shared") unless consent_confirmed_at
  end
end