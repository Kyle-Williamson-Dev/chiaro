class CallApplication < ApplicationRecord
  belongs_to :casting_call
  belongs_to :applicant, class_name: "User"
  belongs_to :booking, optional: true

  enum :status, { pending: 0, accepted: 1, declined: 2, withdrawn: 3 }

  validates :note, length: { maximum: 1000 }
  validates :applicant_id, uniqueness: { scope: :casting_call_id, message: "has already applied to this call" }
  validate :can_apply, on: :create

  def model_user
    casting_call.user.model_role? ? casting_call.user : applicant
  end

  def photographer_user
    casting_call.user.photographer_role? ? casting_call.user : applicant
  end

  # The model declined this photographer's connection at some point.
  def blocked?
    Connection.declined.between(model_user, photographer_user).exists?
  end

  # Saves the booking request, connects the two, and fills the call when the last spot goes.
  def accept_with!(booking, pledged_at:)
    transaction do
      booking.save!(context: [:create, :request])
      connect!(pledged_at)
      update!(status: :accepted, booking: booking, boundaries_pledged_at: pledged_at)
      casting_call.update!(status: :filled) unless casting_call.spots_left.positive?
    end
  end

  private

  def connect!(pledged_at)
    connection = Connection.between(model_user, photographer_user).first
    if connection.nil?
      Connection.create!(requester: applicant, recipient: casting_call.user, status: :accepted,
                         responded_at: Time.current, boundaries_pledged_at: pledged_at)
    elsif connection.pending?
      connection.update!(status: :accepted, responded_at: Time.current,
                         boundaries_pledged_at: connection.boundaries_pledged_at || pledged_at)
    end
  end

  def can_apply
    call = casting_call
    return unless call && applicant

    if !call.open_for_applications?
      errors.add(:base, "This call isn't taking applications")
    elsif !call.opposite?(applicant)
      errors.add(:base, "This call is for #{call.seeking.pluralize}")
    elsif blocked?
      errors.add(:base, "You can't apply to this call")
    elsif applicant.has_pending_feedback?
      errors.add(:base, "Leave your outstanding feedback before applying")
    elsif applicant.photographer_role? && boundaries_pledged_at.nil?
      errors.add(:base, "Please confirm you'll respect #{call.user.display_name}'s boundaries")
    end
  end
end