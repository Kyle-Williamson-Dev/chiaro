class WorkshopSpot < ApplicationRecord
  belongs_to :workshop
  belongs_to :photographer, class_name: "User"
  has_many :feedbacks, class_name: "WorkshopFeedback", dependent: :destroy
  has_many :safety_reports, dependent: :destroy

  enum :status, { reserved: 0, cancelled: 1, no_show: 2, credited: 3 }

  validates :photographer_id, uniqueness: { scope: :workshop_id }
  validate :photographer_must_be_a_photographer
  validate :workshop_must_have_room, on: :create

  def cancel!
    update!(status: :cancelled, cancelled_at: Time.current)
  end

  def mark_no_show!
    update!(status: :no_show)
  end

  def party?(user)
    user.present? && (user == photographer || user == workshop.host)
  end

  def other_party_for(user)
    user == photographer ? workshop.host : photographer
  end

  def both_sides_posted?
    feedbacks.distinct.count(:author_id) >= 2
  end

  def awaiting_feedback_from?(user)
    !feedbacks.exists?(author_id: user.id) && !safety_reports.exists?(reporter_id: user.id)
  end

  # Hidden until both have posted, then visible to the two of them (and admins).
  def visible_feedbacks_for(user)
    return feedbacks if both_sides_posted? || user.admin_role?
    feedbacks.where(author: user)
  end

  private

  def photographer_must_be_a_photographer
    errors.add(:photographer, "must be a photographer") if photographer && !photographer.photographer_role?
  end

  def workshop_must_have_room
    errors.add(:workshop, "is full") if workshop&.full?
  end
end