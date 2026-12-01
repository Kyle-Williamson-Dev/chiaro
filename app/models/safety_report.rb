class SafetyReport < ApplicationRecord
  belongs_to :booking, optional: true
  belongs_to :workshop_spot, optional: true
  belongs_to :reporter, class_name: "User"

  enum :status, { pending_review: 0, reviewed: 1 }

  validates :body, presence: true, length: { minimum: 10 }
  validates :reporter_id, uniqueness: { scope: :booking_id }, if: :booking_id
  validates :reporter_id, uniqueness: { scope: :workshop_spot_id }, if: :workshop_spot_id
  validate :exactly_one_subject
  validate :reporter_is_party

  def other_party
    if booking
      reporter_id == booking.model_id ? booking.photographer : booking.model
    else
      workshop_spot.other_party_for(reporter)
    end
  end

  def subject_label
    booking ? "Booking" : "Workshop: #{workshop_spot.workshop.title}"
  end

  def mark_reviewed!(note)
    update!(status: :reviewed, reviewed_at: Time.current, admin_note: note.presence)
  end

  private

  def exactly_one_subject
    if [booking, workshop_spot].compact.size != 1
      errors.add(:base, "A report must be about one booking or one workshop")
    end
  end

  def reporter_is_party
    return unless reporter

    if booking && ![booking.model_id, booking.photographer_id].include?(reporter_id)
      errors.add(:reporter, "must be part of this booking")
    elsif workshop_spot && !workshop_spot.party?(reporter)
      errors.add(:reporter, "must be part of this workshop")
    end
  end
end